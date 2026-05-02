import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/security/secure_storage_codec.dart';
import '../../../../core/security/security_providers.dart';
import '../../../../core/security/security_service.dart';
import '../../../../core/security/storage_service.dart';
import '../../../../domain/entities/auth_user.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../data/otp_accounts_hydrator.dart';
import '../../domain/entities/otp_entry.dart';
import '../../domain/exceptions/otp_scan_failure.dart';
import '../../domain/services/base32_secret_validator.dart';
import '../../domain/services/otpauth_parser.dart';
import 'otp_sync_providers.dart';

final otpauthParserProvider = Provider((ref) => const OtpauthParser());
final base32SecretValidatorProvider = Provider(
  (ref) => const Base32SecretValidator(),
);
final secureStorageCodecProvider = Provider<SecureStorageCodec>(
  (ref) => SecureStorageCodec(ref.watch(securityServiceProvider)),
);
final otpAccountsHydratorProvider = Provider<OtpAccountsHydrator>((ref) {
  return OtpAccountsHydrator(
    codec: ref.watch(secureStorageCodecProvider),
    storage: ref.watch(storageServiceProvider),
    securityService: ref.watch(securityServiceProvider),
    syncService: ref.watch(firestoreAccountSyncServiceProvider),
  );
});

final initialOtpEntriesProvider = Provider<List<OtpEntry>>((ref) => const []);

class OtpAccountsState {
  const OtpAccountsState({
    required this.entries,
    this.isHydrating = false,
    this.error,
  });

  final List<OtpEntry> entries;
  final bool isHydrating;
  final Object? error;

  OtpAccountsState copyWith({
    List<OtpEntry>? entries,
    bool? isHydrating,
    Object? error = _sentinel,
  }) {
    return OtpAccountsState(
      entries: entries ?? this.entries,
      isHydrating: isHydrating ?? this.isHydrating,
      error: identical(error, _sentinel) ? this.error : error,
    );
  }
}

const _sentinel = Object();

final otpAccountsControllerProvider =
    NotifierProvider<OtpAccountsController, OtpAccountsState>(
      OtpAccountsController.new,
    );

final otpEntriesProvider = Provider<List<OtpEntry>>(
  (ref) =>
      ref.watch(otpAccountsControllerProvider.select((state) => state.entries)),
);

final otpAccountsIsHydratingProvider = Provider<bool>(
  (ref) => ref.watch(
    otpAccountsControllerProvider.select((state) => state.isHydrating),
  ),
);

final otpAccountsErrorProvider = Provider<Object?>(
  (ref) =>
      ref.watch(otpAccountsControllerProvider.select((state) => state.error)),
);

class OtpAccountsController extends Notifier<OtpAccountsState> {
  @override
  OtpAccountsState build() {
    return OtpAccountsState(entries: ref.watch(initialOtpEntriesProvider));
  }

  Future<void> hydrate(AuthUser? user) async {
    state = state.copyWith(isHydrating: true, error: null);

    try {
      final entries = await ref.read(otpAccountsHydratorProvider).hydrate(user);
      state = OtpAccountsState(entries: entries);
    } on Exception catch (error) {
      state = state.copyWith(isHydrating: false, error: error);
    }
  }

  Future<OtpEntry> addFromRawValue(String rawValue) async {
    final entry = ref.read(otpauthParserProvider).parse(rawValue);
    return _addEntry(entry);
  }

  Future<OtpEntry> addManual({
    required String issuer,
    required String accountName,
    required String secret,
  }) async {
    final validator = ref.read(base32SecretValidatorProvider);
    final normalizedSecret = validator.normalize(secret);

    return _addEntry(
      OtpEntry(
        secret: normalizedSecret,
        issuer: issuer.trim(),
        accountName: accountName.trim(),
      ),
    );
  }

  Future<OtpEntry> _addEntry(OtpEntry entry) async {
    final duplicate = state.entries.any((existing) => existing.id == entry.id);
    if (duplicate) {
      throw const OtpScanFailure('This OTP entry already exists.');
    }

    final updatedEntries = [...state.entries, entry];
    try {
      await ref
          .read(otpAccountsHydratorProvider)
          .persistEntries(
            ref.read(authRepositoryProvider).currentUser,
            updatedEntries,
          );
      state = OtpAccountsState(entries: updatedEntries);
      return entry;
    } on StorageFailure catch (error) {
      throw OtpScanFailure(error.message);
    } on SecurityFailure catch (error) {
      throw OtpScanFailure(error.message);
    }
  }
}
