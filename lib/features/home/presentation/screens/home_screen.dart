import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_breakpoints.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radii.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/auth_card.dart';
import '../../../../core/widgets/gradient_button.dart';
import '../../../../core/widgets/status_banner.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../otp/presentation/providers/otp_entries_provider.dart';
import '../../../otp/presentation/providers/otp_timer_provider.dart';
import '../../../otp/presentation/screens/otp_scanner_screen.dart';
import '../../../otp/presentation/widgets/add_account_modal.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  static const routeName = 'home';
  static const routePath = '/home';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authCurrentUserProvider);
    final otpItems = ref.watch(otpListProvider);
    final isHydrating = ref.watch(otpAccountsIsHydratingProvider);
    final error = ref.watch(otpAccountsErrorProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _HomeTopBar(onAddPressed: () => _showAddOptions(context)),
        const SizedBox(height: AppSpacing.xs),
        Text(
          user?.isLocal == true ? 'Local' : (user?.email ?? 'Guest'),
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: Theme.of(context).brightness == Brightness.dark
                ? AppColors.darkTextSecondary
                : AppColors.lightTextSecondary,
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        Expanded(
          child: _AccountsLayout(
            items: otpItems,
            isLoading: isHydrating && otpItems.isEmpty,
            error: error,
          ),
        ),
      ],
    );
  }

  Future<void> _showAddOptions(BuildContext rootContext) {
    return showModalBottomSheet<void>(
      context: rootContext,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: AuthCard(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  GradientButton(
                    label: 'Scan QR Code',
                    icon: Icons.qr_code_scanner_rounded,
                    onPressed: () {
                      Navigator.of(context).pop();
                      rootContext.push(OtpScannerScreen.routePath);
                    },
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  OutlinedButton.icon(
                    onPressed: () {
                      Navigator.of(context).pop();
                      showAddAccountModal(rootContext);
                    },
                    icon: const Icon(Icons.add_circle_outline_rounded),
                    label: const Text('Add Account Manually'),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _HomeTopBar extends StatelessWidget {
  const _HomeTopBar({required this.onAddPressed});

  final VoidCallback onAddPressed;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            'Authenticator',
            style: Theme.of(context).textTheme.headlineLarge,
          ),
        ),
        DecoratedBox(
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface,
            shape: BoxShape.circle,
          ),
          child: IconButton(
            onPressed: onAddPressed,
            icon: const Icon(Icons.add_rounded),
            tooltip: 'Add account',
          ),
        ),
      ],
    );
  }
}

class _AccountsLayout extends StatelessWidget {
  const _AccountsLayout({
    required this.items,
    required this.isLoading,
    required this.error,
  });

  final List<OtpListItem> items;
  final bool isLoading;
  final Object? error;

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 240),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      transitionBuilder: (child, animation) {
        return FadeTransition(
          opacity: animation,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, 0.03),
              end: Offset.zero,
            ).animate(animation),
            child: child,
          ),
        );
      },
      child: _buildBody(context),
    );
  }

  Widget _buildBody(BuildContext context) {
    if (isLoading) {
      return const Center(
        key: ValueKey('accounts_loading'),
        child: CircularProgressIndicator(),
      );
    }

    if (error != null && items.isEmpty) {
      return ListView(
        key: const ValueKey('accounts_error'),
        physics: const BouncingScrollPhysics(),
        children: const [
          StatusBanner(
            message:
                'Unable to load your accounts right now. Please try again.',
          ),
        ],
      );
    }

    if (items.isEmpty) {
      return ListView(
        key: const ValueKey('accounts_empty'),
        physics: const BouncingScrollPhysics(),
        children: const [_EmptyStateCard()],
      );
    }

    return LayoutBuilder(
      key: const ValueKey('accounts_content'),
      builder: (context, constraints) {
        final useGrid = constraints.maxWidth >= AppBreakpoints.medium;

        if (!useGrid) {
          return ListView.separated(
            physics: const BouncingScrollPhysics(),
            itemCount: items.length,
            separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
            itemBuilder: (context, index) =>
                _OtpAccountCard(item: items[index]),
          );
        }

        return GridView.builder(
          physics: const BouncingScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            crossAxisSpacing: AppSpacing.sm,
            mainAxisSpacing: AppSpacing.sm,
            childAspectRatio: 1.75,
          ),
          itemCount: items.length,
          itemBuilder: (context, index) => _OtpAccountCard(item: items[index]),
        );
      },
    );
  }
}

class _EmptyStateCard extends StatelessWidget {
  const _EmptyStateCard();

  @override
  Widget build(BuildContext context) {
    return AuthCard(
      title: 'No codes yet',
      subtitle: 'Tap + or scan a QR code to add your first account.',
      child: const SizedBox.shrink(),
    );
  }
}

class _OtpAccountCard extends StatelessWidget {
  const _OtpAccountCard({required this.item});

  final OtpListItem item;

  @override
  Widget build(BuildContext context) {
    final entry = item.entry;
    final otp = item.code;
    final theme = Theme.of(context);

    return AuthCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: SizedBox(
        height: 192,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    entry.issuer,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () async {
                    await Clipboard.setData(ClipboardData(text: otp.value));
                    await HapticFeedback.lightImpact();
                    if (!context.mounted) {
                      return;
                    }
                    ScaffoldMessenger.of(context)
                      ..hideCurrentSnackBar()
                      ..showSnackBar(
                        SnackBar(
                          content: Text('Copied code for ${entry.issuer}.'),
                        ),
                      );
                  },
                  icon: const Icon(Icons.copy_rounded),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints.tightFor(
                    width: 32,
                    height: 32,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              entry.domain,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall?.copyWith(
                color: Theme.of(context).brightness == Brightness.dark
                    ? AppColors.darkTextSecondary
                    : AppColors.lightTextSecondary,
              ),
            ),
            const Spacer(),
            OTPText(secret: entry.secret, isLarge: true, showCountdown: false),
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(AppRadii.md),
                    child: TweenAnimationBuilder<double>(
                      tween: Tween<double>(end: otp.progress),
                      duration: const Duration(milliseconds: 950),
                      curve: Curves.linear,
                      builder: (context, value, child) {
                        return LinearProgressIndicator(
                          minHeight: 3,
                          value: value,
                          backgroundColor: AppColors.primary.withValues(
                            alpha: 0.12,
                          ),
                          valueColor: const AlwaysStoppedAnimation<Color>(
                            AppColors.primary,
                          ),
                        );
                      },
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Text(
                  '${otp.remainingSeconds}s',
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: AppColors.primary,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
