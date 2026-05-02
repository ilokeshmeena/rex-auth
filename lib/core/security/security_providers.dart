import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../features/auth/presentation/providers/auth_providers.dart';
import 'key_derivation_service.dart';
import 'security_service.dart';
import 'storage_service.dart';

final sharedPreferencesProvider = Provider<SharedPreferences>((ref) {
  throw UnimplementedError(
    'sharedPreferencesProvider must be overridden at app startup.',
  );
});

final environmentKeyProvider = Provider<String>(
  (ref) => const String.fromEnvironment('ENV_KEY'),
);

final keyDerivationServiceProvider = Provider(
  (ref) => const KeyDerivationService(),
);

final securityServiceProvider = Provider<SecurityService>((ref) {
  return SecurityService(
    authRepository: ref.watch(authRepositoryProvider),
    keyDerivationService: ref.watch(keyDerivationServiceProvider),
    environmentKey: ref.watch(environmentKeyProvider),
  );
});

final storageServiceProvider = Provider<StorageService>((ref) {
  return StorageService(
    ref.watch(sharedPreferencesProvider),
    ref.watch(securityServiceProvider),
  );
});
