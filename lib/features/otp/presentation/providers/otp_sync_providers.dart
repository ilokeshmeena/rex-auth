import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/bootstrap/app_bootstrap.dart';
import '../../../../core/security/security_providers.dart';
import '../../data/firestore_account_sync_service.dart';

final firestoreProvider = Provider<FirebaseFirestore?>((ref) {
  final bootstrap = ref.watch(appBootstrapStateProvider);
  if (!bootstrap.firebaseEnabled) {
    return null;
  }

  return FirebaseFirestore.instance;
});

final connectivityProvider = Provider((ref) => Connectivity());

final firestoreAccountSyncServiceProvider =
    Provider<FirestoreAccountSyncService>((ref) {
      return FirestoreAccountSyncService(
        firestore: ref.watch(firestoreProvider),
        securityService: ref.watch(securityServiceProvider),
        preferences: ref.watch(sharedPreferencesProvider),
        firebaseEnabled: ref.watch(appBootstrapStateProvider).firebaseEnabled,
      );
    });

final connectivityRetryBridgeProvider = Provider<void>((ref) {
  final connectivity = ref.watch(connectivityProvider);
  final service = ref.watch(firestoreAccountSyncServiceProvider);

  final subscription = connectivity.onConnectivityChanged.listen((
    List<ConnectivityResult> results,
  ) async {
    final online = results.any((result) => result != ConnectivityResult.none);
    if (!online) {
      return;
    }

    await service.flushQueue();
  });

  ref.onDispose(subscription.cancel);
});
