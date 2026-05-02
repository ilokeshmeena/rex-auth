import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/otp/presentation/providers/otp_timer_provider.dart';
import '../theme/app_colors.dart';
import '../theme/app_radii.dart';
import '../theme/app_shadows.dart';
import '../theme/app_spacing.dart';

class AuthCard extends StatelessWidget {
  const AuthCard({
    required this.child,
    this.title,
    this.subtitle,
    this.eyebrow,
    this.padding = const EdgeInsets.all(AppSpacing.md),
    super.key,
  });

  final String? title;
  final String? subtitle;
  final String? eyebrow;
  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 240),
      curve: Curves.easeOutCubic,
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : AppColors.lightSurface,
        borderRadius: BorderRadius.circular(AppRadii.xl),
        border: Border.all(
          color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
        ),
        boxShadow: AppShadows.card(theme.brightness),
      ),
      child: Padding(
        padding: padding,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (eyebrow != null) ...[
              OTPText(text: eyebrow!),
              const SizedBox(height: AppSpacing.sm),
            ],
            if (title != null) ...[
              Text(title!, style: theme.textTheme.headlineMedium),
              if (subtitle != null) ...[
                const SizedBox(height: AppSpacing.xs),
                Text(subtitle!, style: theme.textTheme.bodyMedium),
              ],
              const SizedBox(height: AppSpacing.md),
            ],
            child,
          ],
        ),
      ),
    );
  }
}

class OTPText extends ConsumerWidget {
  const OTPText({
    this.text,
    this.secret,
    this.showProgress = false,
    this.isLarge = false,
    this.showCountdown = true,
    super.key,
  }) : assert(text != null || secret != null);

  final String? text;
  final String? secret;
  final bool showProgress;
  final bool isLarge;
  final bool showCountdown;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (secret == null) {
      return _OtpLabel(text: text!, isLarge: isLarge);
    }

    final otp = ref.watch(otpCodeProvider(secret!));
    final secondary = Theme.of(context).brightness == Brightness.dark
        ? AppColors.darkTextSecondary
        : AppColors.lightTextSecondary;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _OtpLabel(text: otp.value, isLarge: isLarge),
            if (showCountdown) ...[
              const SizedBox(width: AppSpacing.xs),
              Text(
                '${otp.remainingSeconds}s',
                style: Theme.of(
                  context,
                ).textTheme.labelMedium?.copyWith(color: secondary),
              ),
            ],
          ],
        ),
        if (showProgress) ...[
          const SizedBox(height: AppSpacing.xs),
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadii.md),
            child: TweenAnimationBuilder<double>(
              tween: Tween<double>(end: otp.progress),
              duration: const Duration(milliseconds: 950),
              curve: Curves.linear,
              builder: (context, value, child) {
                return LinearProgressIndicator(
                  minHeight: 3,
                  value: value,
                  backgroundColor: AppColors.primary.withValues(alpha: 0.12),
                  valueColor: const AlwaysStoppedAnimation<Color>(
                    AppColors.primary,
                  ),
                );
              },
            ),
          ),
        ],
      ],
    );
  }
}

class _OtpLabel extends StatelessWidget {
  const _OtpLabel({required this.text, this.isLarge = false});

  final String text;
  final bool isLarge;

  @override
  Widget build(BuildContext context) {
    if (isLarge) {
      return Text(
        text.toUpperCase(),
        style: Theme.of(context).textTheme.displaySmall?.copyWith(
          fontSize: 38,
          fontWeight: FontWeight.w700,
          letterSpacing: 4,
          color: Theme.of(context).colorScheme.onSurface,
        ),
      );
    }

    return Text(
      text.toUpperCase(),
      style: Theme.of(context).textTheme.labelMedium?.copyWith(
        letterSpacing: 2.4,
        color: AppColors.primary,
      ),
    );
  }
}
