import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/security/security_service.dart';
import '../domain/entities/otp_entry.dart';

class FirestoreAccountSyncService {
  FirestoreAccountSyncService({
    required FirebaseFirestore? firestore,
    required SecurityService securityService,
    required SharedPreferences preferences,
    required bool firebaseEnabled,
  }) : _firestore = firestore,
       _securityService = securityService,
       _preferences = preferences,
       _firebaseEnabled = firebaseEnabled;

  static const _pendingQueueKey = 'pending_account_sync_writes';

  final FirebaseFirestore? _firestore;
  final SecurityService _securityService;
  final SharedPreferences _preferences;
  final bool _firebaseEnabled;

  bool get isAvailable => _firebaseEnabled && _firestore != null;

  Future<List<OtpEntry>> downloadAccounts(String uid) async {
    if (!isAvailable) {
      return const [];
    }

    final query = await _firestore!
        .collection('users')
        .doc(uid)
        .collection('accounts')
        .get();

    final keyMaterial = _securityService.keyMaterialForUserId(uid);
    final entries = <OtpEntry>[];

    for (final doc in query.docs) {
      final data = doc.data();
      final encryptedData = data['encryptedData'] as String?;
      final iv = data['iv'] as String?;
      final salt = data['salt'] as String?;
      if (encryptedData == null || iv == null || salt == null) {
        continue;
      }

      final decrypted = await _securityService.decryptWithKeyMaterial(
        cipher: EncryptedPayload(ciphertext: encryptedData, iv: iv, salt: salt),
        keyMaterial: keyMaterial,
      );

      final payload = jsonDecode(decrypted);
      if (payload is! Map<String, dynamic>) {
        continue;
      }

      entries.add(
        OtpEntry(
          secret: payload['secret'] as String? ?? '',
          issuer: payload['issuer'] as String? ?? '',
          accountName: payload['accountName'] as String? ?? '',
          createdAt:
              (data['createdAt'] as Timestamp?)?.toDate().toUtc() ??
              DateTime.tryParse(payload['createdAt'] as String? ?? '')?.toUtc(),
          updatedAt:
              (data['updatedAt'] as Timestamp?)?.toDate().toUtc() ??
              DateTime.tryParse(payload['updatedAt'] as String? ?? '')?.toUtc(),
        ),
      );
    }

    return entries;
  }

  Future<void> uploadAccounts({
    required String uid,
    required List<OtpEntry> entries,
  }) async {
    if (!isAvailable) {
      return;
    }

    final batch = _firestore!.batch();
    final keyMaterial = _securityService.keyMaterialForUserId(uid);

    for (final entry in entries) {
      final encrypted = await _securityService.encryptWithKeyMaterial(
        secret: jsonEncode({
          'secret': entry.secret,
          'issuer': entry.issuer,
          'accountName': entry.accountName,
          'createdAt': entry.createdAt.toUtc().toIso8601String(),
          'updatedAt': entry.updatedAt.toUtc().toIso8601String(),
        }),
        keyMaterial: keyMaterial,
      );

      batch.set(_accountRef(uid, entry.id), {
        'encryptedData': encrypted.ciphertext,
        'iv': encrypted.iv,
        'salt': encrypted.salt,
        'createdAt': Timestamp.fromDate(entry.createdAt.toUtc()),
        'updatedAt': Timestamp.fromDate(entry.updatedAt.toUtc()),
      }, SetOptions(merge: true));
    }

    await batch.commit();
  }

  Future<void> enqueueUpload({
    required String uid,
    required List<OtpEntry> entries,
  }) async {
    final queue = _readQueue();
    final entryMap = {
      'uid': uid,
      'accounts': entries
          .map(
            (entry) => {
              'secret': entry.secret,
              'issuer': entry.issuer,
              'accountName': entry.accountName,
              'createdAt': entry.createdAt.toUtc().toIso8601String(),
              'updatedAt': entry.updatedAt.toUtc().toIso8601String(),
            },
          )
          .toList(growable: false),
      'enqueuedAt': DateTime.now().toUtc().toIso8601String(),
    };

    queue.removeWhere((item) => item['uid'] == uid);
    queue.add(entryMap);
    await _preferences.setString(_pendingQueueKey, jsonEncode(queue));
  }

  Future<void> flushQueue() async {
    if (!isAvailable) {
      return;
    }

    final queue = _readQueue();
    if (queue.isEmpty) {
      return;
    }

    final remaining = <Map<String, dynamic>>[];
    for (final item in queue) {
      try {
        final uid = item['uid'] as String?;
        final accounts = item['accounts'] as List<dynamic>?;
        if (uid == null || accounts == null) {
          continue;
        }

        final entries = accounts
            .whereType<Map<String, dynamic>>()
            .map(
              (json) => OtpEntry(
                secret: json['secret'] as String? ?? '',
                issuer: json['issuer'] as String? ?? '',
                accountName: json['accountName'] as String? ?? '',
                createdAt: DateTime.tryParse(
                  json['createdAt'] as String? ?? '',
                )?.toUtc(),
                updatedAt: DateTime.tryParse(
                  json['updatedAt'] as String? ?? '',
                )?.toUtc(),
              ),
            )
            .toList(growable: false);
        await uploadAccounts(uid: uid, entries: entries);
      } on Exception catch (error) {
        debugPrint('Queued Firestore sync failed: $error');
        remaining.add(item);
      }
    }

    if (remaining.isEmpty) {
      await _preferences.remove(_pendingQueueKey);
      return;
    }

    await _preferences.setString(_pendingQueueKey, jsonEncode(remaining));
  }

  List<Map<String, dynamic>> _readQueue() {
    final raw = _preferences.getString(_pendingQueueKey);
    if (raw == null || raw.isEmpty) {
      return <Map<String, dynamic>>[];
    }

    final decoded = jsonDecode(raw);
    if (decoded is! List<dynamic>) {
      return <Map<String, dynamic>>[];
    }

    return decoded.whereType<Map<String, dynamic>>().toList(growable: true);
  }

  DocumentReference<Map<String, dynamic>> _accountRef(String uid, String id) {
    final docId = base64UrlEncode(utf8.encode(id));
    return _firestore!
        .collection('users')
        .doc(uid)
        .collection('accounts')
        .doc(docId);
  }
}
