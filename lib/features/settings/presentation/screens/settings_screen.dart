import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/auth_card.dart';
import '../../../../core/theme/theme_mode_controller.dart';
import '../../../../core/widgets/gradient_button.dart';
import '../../../auth/presentation/providers/auth_providers.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  static const routeName = 'settings';
  static const routePath = '/settings';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider);
    final isDarkMode = themeMode == ThemeMode.dark;
    final authState = ref.watch(authStateChangesProvider);
    final authActionState = ref.watch(authActionControllerProvider);
    final isLoading = authActionState.isLoading;
    final user = authState.valueOrNull;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Settings', style: Theme.of(context).textTheme.headlineLarge),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Global controls live here. The theme toggle is already connected to the Riverpod app state.',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: AppSpacing.lg),
          AuthCard(
            title: 'Appearance',
            subtitle: 'Switch between polished light and dark modes.',
            child: SwitchListTile(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.sm,
              ),
              title: const Text('Dark mode'),
              subtitle: const Text(
                'Toggle between the app light and dark themes.',
              ),
              value: isDarkMode,
              onChanged: (value) {
                ref.read(themeModeProvider.notifier).setDarkMode(value);
              },
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          AuthCard(
            title: 'Account',
            subtitle: user?.isLocal == true
                ? 'You are exploring locally. Logging out returns you to onboarding.'
                : 'Your Firebase session is active and can be cleared from here.',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  user?.email ?? 'No active account',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: AppSpacing.md),
                GradientButton(
                  label: 'Logout',
                  icon: Icons.logout_rounded,
                  isLoading: isLoading,
                  onPressed: user == null || isLoading
                      ? null
                      : () {
                          ref
                              .read(authActionControllerProvider.notifier)
                              .signOut();
                        },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
