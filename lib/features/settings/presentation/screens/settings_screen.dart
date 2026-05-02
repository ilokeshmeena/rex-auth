import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/auth_card.dart';
import '../../../../core/theme/theme_mode_controller.dart';
import '../../../../core/widgets/gradient_button.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../auth/presentation/screens/login_screen.dart';
import 'privacy_policy_screen.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  static const routeName = 'settings';
  static const routePath = '/settings';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider);
    final isDarkMode = themeMode == ThemeMode.dark;
    final isLoading = ref.watch(authActionIsLoadingProvider);
    final authState = ref.watch(authStateChangesProvider);
    final signedInUser = ref.watch(authStateProvider);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.md),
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
                vertical: AppSpacing.xs,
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
            title: 'Privacy',
            subtitle: 'Review how RexAuth handles data and privacy.',
            child: ListTile(
              contentPadding: const EdgeInsets.all(AppSpacing.md),
              leading: const Icon(Icons.privacy_tip_outlined),
              title: const Text('Privacy Policy'),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => context.push(PrivacyPolicyScreen.routePath),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          AuthCard(
            title: 'Account',
            subtitle:
                'Manage your account session and cross-device sync access.',
            child: authState.when(
              data: (_) {
                final isSignedIn = signedInUser != null;

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      isSignedIn
                          ? 'Logged in as ${signedInUser.email}'
                          : 'Not signed in',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      isSignedIn
                          ? 'Your encrypted accounts can sync across devices.'
                          : 'Sign in to sync across devices.',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    if (isSignedIn)
                      OutlinedButton.icon(
                        onPressed: isLoading
                            ? null
                            : () {
                                ref
                                    .read(authActionControllerProvider.notifier)
                                    .signOut();
                              },
                        icon: isLoading
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.logout_rounded),
                        label: const Text('Logout'),
                      )
                    else
                      GradientButton(
                        label: 'Sign in to sync across devices',
                        icon: Icons.login_rounded,
                        onPressed: isLoading
                            ? null
                            : () => context.push(LoginScreen.routePath),
                      ),
                  ],
                );
              },
              error: (_, __) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Not signed in',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      'Sign in to sync across devices.',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    GradientButton(
                      label: 'Sign in to sync across devices',
                      icon: Icons.login_rounded,
                      onPressed: () => context.push(LoginScreen.routePath),
                    ),
                  ],
                );
              },
              loading: () => const Padding(
                padding: EdgeInsets.all(AppSpacing.md),
                child: Center(child: CircularProgressIndicator()),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
