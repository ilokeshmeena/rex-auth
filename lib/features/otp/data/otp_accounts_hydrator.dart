import '../../../../core/security/secure_storage_codec.dart';
import '../../../../core/security/security_service.dart';
import '../../../../core/security/storage_service.dart';
import '../../../../domain/entities/auth_user.dart';
import '../domain/entities/otp_entry.dart';
import 'firestore_account_sync_service.dart';

class OtpAccountsHydrator {
  const OtpAccountsHydrator({
    required SecureStorageCodec codec,
    required StorageService storage,
    required SecurityService securityService,
    required FirestoreAccountSyncService syncService,
  }) : _codec = codec,
       _storage = storage,
       _securityService = securityService,
       _syncService = syncService;

  static const storageKeyPrefix = 'otp_entries';

  final SecureStorageCodec _codec;
  final StorageService _storage;
  final SecurityService _securityService;
  final FirestoreAccountSyncService _syncService;

  Future<List<OtpEntry>> hydrate(AuthUser? user) async {
    final localEntries = await _readEntriesFromStorage(
      key: localStorageKey,
      keyMaterial: _securityService.localKeyMaterial(),
    );

    if (user == null || user.isLocal) {
      return localEntries;
    }

    final userEntries = await _readEntriesFromStorage(
      key: storageKeyForUser(user.id),
      keyMaterial: _securityService.keyMaterialForUserId(user.id),
    );

    final cloudEntries = await _downloadCloudEntries(user.id);
    final merged = mergeEntries([
      ...localEntries,
      ...userEntries,
      ...cloudEntries,
    ]);
    await persistEntriesForUser(user.id, merged);
    return merged;
  }

  Future<List<OtpEntry>> readLocalEntries() async {
    return _readEntriesFromStorage(
      key: localStorageKey,
      keyMaterial: _securityService.localKeyMaterial(),
    );
  }

  Future<void> persistEntries(AuthUser? user, List<OtpEntry> entries) async {
    if (user == null || user.isLocal) {
      await persistEntriesForLocal(entries);
      return;
    }

    await persistEntriesForUser(user.id, entries);
  }

  Future<void> persistEntriesForLocal(List<OtpEntry> entries) async {
    final encoded = await _codec.encodeEntries(
      entries: entries,
      keyMaterial: _securityService.localKeyMaterial(),
    );
    await _storage.writeRaw(localStorageKey, encoded);
  }

  Future<void> persistEntriesForUser(String uid, List<OtpEntry> entries) async {
    final encoded = await _codec.encodeEntries(
      entries: entries,
      keyMaterial: _securityService.keyMaterialForUserId(uid),
    );
    await _storage.writeRaw(storageKeyForUser(uid), encoded);

    if (!_syncService.isAvailable) {
      return;
    }

    try {
      await _syncService.uploadAccounts(uid: uid, entries: entries);
      await _syncService.flushQueue();
    } on Exception {
      await _syncService.enqueueUpload(uid: uid, entries: entries);
    }
  }

  List<OtpEntry> mergeEntries(List<OtpEntry> entries) {
    final merged = <String, OtpEntry>{};

    for (final entry in entries) {
      final existing = merged[entry.id];
      if (existing == null ||
          entry.updatedAt.toUtc().isAfter(existing.updatedAt.toUtc())) {
        merged[entry.id] = entry;
      }
    }

    final values = merged.values.toList(growable: false)
      ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    return values;
  }

  Future<List<OtpEntry>> _downloadCloudEntries(String uid) async {
    if (!_syncService.isAvailable) {
      return const [];
    }

    try {
      final entries = await _syncService.downloadAccounts(uid);
      await _syncService.flushQueue();
      return entries;
    } on Exception {
      return const [];
    }
  }

  Future<List<OtpEntry>> _readEntriesFromStorage({
    required String key,
    required String keyMaterial,
  }) async {
    final encoded = _storage.readRaw(key);
    if (encoded == null || encoded.isEmpty) {
      return const [];
    }

    return _codec.decodeEntries(encoded: encoded, keyMaterial: keyMaterial);
  }

  String get localStorageKey => '$storageKeyPrefix.local';

  String storageKeyForUser(String uid) => '$storageKeyPrefix.user.$uid';
}
