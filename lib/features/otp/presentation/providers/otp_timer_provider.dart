import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/otp_code.dart';
import '../../domain/services/otp_service.dart';

final otpServiceProvider = Provider((ref) => const OtpService());

final otpTimerProvider = StreamProvider<DateTime>((ref) {
  final controller = StreamController<DateTime>();
  Timer? timer;

  Duration _nextTickDelay(DateTime now) {
    final elapsedThisSecond = Duration(
      milliseconds: now.millisecond,
      microseconds: now.microsecond,
    );
    return const Duration(seconds: 1) - elapsedThisSecond;
  }

  void scheduleNextTick() {
    final now = DateTime.now();
    final nextTickDelay = _nextTickDelay(now);

    timer = Timer(nextTickDelay, () {
      if (controller.isClosed) {
        return;
      }

      controller.add(DateTime.now());
      scheduleNextTick();
    });
  }

  controller.add(DateTime.now());
  scheduleNextTick();

  ref.onDispose(() {
    timer?.cancel();
    controller.close();
  });

  return controller.stream;
});

final otpCodeProvider = Provider.family<OtpCode, String>((ref, secret) {
  final now = ref.watch(otpTimerProvider).value ?? DateTime.now();
  final service = ref.watch(otpServiceProvider);

  return service.generateTotp(secret: secret, timestamp: now);
});
