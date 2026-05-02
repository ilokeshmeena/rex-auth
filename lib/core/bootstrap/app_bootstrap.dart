import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../data/datasources/local_session_data_source.dart';
import '../../data/repositories/firebase_auth_repository.dart';
import '../../features/otp/data/firestore_account_sync_service.dart';
import '../../features/otp/data/otp_accounts_hydrator.dart';
import '../../features/otp/domain/entities/otp_entry.dart';
import '../../domain/repositories/auth_repository.dart';
import '../security/key_derivation_service.dart';
import '../security/secure_storage_codec.dart';
import '../security/security_service.dart';
import '../security/storage_service.dart';

final appBootstrapStateProvider = Provider<AppBootstrapState>(
  (ref) => const AppBootstrapState(firebaseEnabled: false),
);

class AppBootstrapState {
  const AppBootstrapState({required this.firebaseEnabled, this.firebaseError});

  final bool firebaseEnabled;
  final String? firebaseError;
}

class AppBootstrapResult {
  const AppBootstrapResult({
    required this.bootstrapState,
    required this.authRepository,
    required this.sharedPreferences,
    required this.firestore,
    required this.initialOtpEntries,
  });

  final AppBootstrapState bootstrapState;
  final AuthRepository authRepository;
  final SharedPreferences sharedPreferences;
  final FirebaseFirestore? firestore;
  final List<OtpEntry> initialOtpEntries;
}

class AppBootstrap {
  const AppBootstrap._();

  static Future<AppBootstrapResult> initialize() async {
    var firebaseEnabled = false;
    String? firebaseError;

    try {
      await Firebase.initializeApp();
      firebaseEnabled = true;
    } on Exception catch (error) {
      firebaseError = error.toString();
    }

    final preferences = await SharedPreferences.getInstance();
    final localSessionDataSource = LocalSessionDataSource(preferences);
    final authRepository = await FirebaseAuthRepository.create(
      firebaseAuth: firebaseEnabled ? FirebaseAuth.instance : null,
      firebaseEnabled: firebaseEnabled,
      localSessionDataSource: localSessionDataSource,
    );
    final securityService = SecurityService(
      authRepository: authRepository,
      keyDerivationService: const KeyDerivationService(),
      environmentKey: const String.fromEnvironment('ENV_KEY'),
    );
    final hydrator = OtpAccountsHydrator(
      codec: SecureStorageCodec(securityService),
      storage: StorageService(preferences, securityService),
      securityService: securityService,
      syncService: FirestoreAccountSyncService(
        firestore: firebaseEnabled ? FirebaseFirestore.instance : null,
        securityService: securityService,
        preferences: preferences,
        firebaseEnabled: firebaseEnabled,
      ),
    );
    final initialOtpEntries = await hydrator.hydrate(
      authRepository.currentUser,
    );

    return AppBootstrapResult(
      bootstrapState: AppBootstrapState(
        firebaseEnabled: firebaseEnabled,
        firebaseError: firebaseError,
      ),
      authRepository: authRepository,
      sharedPreferences: preferences,
      firestore: firebaseEnabled ? FirebaseFirestore.instance : null,
      initialOtpEntries: initialOtpEntries,
    );
  }
}
