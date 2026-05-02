import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/otp_code.dart';
import '../../domain/entities/otp_entry.dart';
import '../../domain/services/otp_service.dart';
import 'otp_entries_provider.dart';

final otpServiceProvider = Provider((ref) => const OtpService());

final otpTickerProvider = NotifierProvider<OtpTickerNotifier, DateTime>(
  OtpTickerNotifier.new,
);

class OtpTickerNotifier extends Notifier<DateTime> {
  Timer? timer;

  @override
  DateTime build() {
    final now = DateTime.now();

    ref.onDispose(() {
      timer?.cancel();
    });

    _scheduleNextTick();
    return now;
  }

  Duration _nextTickDelay(DateTime now) {
    final elapsedThisSecond = Duration(
      milliseconds: now.millisecond,
      microseconds: now.microsecond,
    );
    return const Duration(seconds: 1) - elapsedThisSecond;
  }

  void _scheduleNextTick() {
    final now = DateTime.now();
    final delay = _nextTickDelay(now);

    timer = Timer(delay, () {
      state = DateTime.now();
      _scheduleNextTick();
    });
  }
}

final otpCodeProvider = Provider.family<OtpCode, String>((ref, secret) {
  final now = ref.watch(otpTickerProvider);
  final service = ref.watch(otpServiceProvider);

  return service.generateTotp(secret: secret, timestamp: now);
});

class OtpListItem {
  const OtpListItem({required this.entry, required this.code});

  final OtpEntry entry;
  final OtpCode code;
}

final otpListProvider = Provider<List<OtpListItem>>((ref) {
  final now = ref.watch(otpTickerProvider);
  final service = ref.watch(otpServiceProvider);
  final entries = ref.watch(otpEntriesProvider);

  return entries
      .map(
        (entry) => OtpListItem(
          entry: entry,
          code: service.generateTotp(secret: entry.secret, timestamp: now),
        ),
      )
      .toList(growable: false);
});
