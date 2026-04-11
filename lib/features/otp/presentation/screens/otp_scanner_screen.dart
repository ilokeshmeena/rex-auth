import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/gradient_button.dart';
import '../../domain/exceptions/otp_scan_failure.dart';
import '../providers/otp_entries_provider.dart';

class OtpScannerScreen extends ConsumerStatefulWidget {
  const OtpScannerScreen({super.key});

  static const routeName = 'otp-scanner';
  static const routePath = '/otp/scanner';

  @override
  ConsumerState<OtpScannerScreen> createState() => _OtpScannerScreenState();
}

class _OtpScannerScreenState extends ConsumerState<OtpScannerScreen> {
  final MobileScannerController _controller = MobileScannerController(
    detectionSpeed: DetectionSpeed.noDuplicates,
    formats: const [BarcodeFormat.qrCode],
  );

  bool _isHandlingScan = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _handleDetect(BarcodeCapture capture) async {
    if (_isHandlingScan) {
      return;
    }

    final rawValue = capture.barcodes.firstOrNull?.rawValue;
    if (rawValue == null || rawValue.trim().isEmpty) {
      return;
    }

    _isHandlingScan = true;
    await _controller.stop();

    try {
      final entry = ref
          .read(otpEntriesProvider.notifier)
          .addFromRawValue(rawValue);
      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text('Added ${entry.issuer} for ${entry.accountName}.'),
          ),
        );
      context.pop();
    } on OtpScanFailure catch (error) {
      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(error.message)));
      _isHandlingScan = false;
      await _controller.start();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).brightness == Brightness.dark
          ? AppColors.darkBackground
          : AppColors.lightBackground,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Column(
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: IconButton(
                  onPressed: () => context.pop(),
                  icon: const Icon(Icons.close_rounded),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Expanded(
                child: Center(
                  child: AspectRatio(
                    aspectRatio: 1,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(AppRadii.xl),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          MobileScanner(
                            controller: _controller,
                            fit: BoxFit.cover,
                            onDetect: _handleDetect,
                            errorBuilder: (context, error) {
                              return ColoredBox(
                                color: Theme.of(context).colorScheme.surface,
                                child: Center(
                                  child: Padding(
                                    padding: const EdgeInsets.all(
                                      AppSpacing.md,
                                    ),
                                    child: Text(
                                      'Camera unavailable. Check camera permissions and try again.',
                                      textAlign: TextAlign.center,
                                      style: Theme.of(
                                        context,
                                      ).textTheme.bodyMedium,
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                          const _ScannerOverlay(),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              GradientButton(
                label: 'Other method',
                onPressed: () => context.pop(),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text('Need help', style: Theme.of(context).textTheme.bodySmall),
            ],
          ),
        ),
      ),
    );
  }
}

class _ScannerOverlay extends StatelessWidget {
  const _ScannerOverlay();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.all(AppSpacing.md),
      child: Stack(
        children: [
          _CornerBracket(top: 0, left: 0),
          _CornerBracket(top: 0, right: 0, quarterTurns: 1),
          _CornerBracket(bottom: 0, right: 0, quarterTurns: 2),
          _CornerBracket(bottom: 0, left: 0, quarterTurns: 3),
        ],
      ),
    );
  }
}

class _CornerBracket extends StatelessWidget {
  const _CornerBracket({
    this.top,
    this.right,
    this.bottom,
    this.left,
    this.quarterTurns = 0,
  });

  final double? top;
  final double? right;
  final double? bottom;
  final double? left;
  final int quarterTurns;

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: top,
      right: right,
      bottom: bottom,
      left: left,
      child: RotatedBox(
        quarterTurns: quarterTurns,
        child: SizedBox(
          width: 48,
          height: 48,
          child: CustomPaint(painter: _CornerPainter()),
        ),
      ),
    );
  }
}

class _CornerPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.primary
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    final path = Path()
      ..moveTo(0, size.height * 0.5)
      ..lineTo(0, 0)
      ..lineTo(size.width * 0.5, 0);

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
