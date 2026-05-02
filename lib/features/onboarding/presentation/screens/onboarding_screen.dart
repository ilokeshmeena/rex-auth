import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_background.dart';
import '../../../../core/widgets/auth_card.dart';
import '../../../../core/widgets/gradient_button.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../auth/presentation/screens/login_screen.dart';
import '../../../auth/presentation/screens/signup_screen.dart';

class OnboardingScreen extends ConsumerWidget {
  const OnboardingScreen({super.key});

  static const routeName = 'onboarding';
  static const routePath = '/onboarding';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isLoading = ref.watch(authActionIsLoadingProvider);

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: AppBackground(
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: AuthCard(
                  eyebrow: 'Secure access',
                  title: 'Welcome to RexAuth',
                  subtitle:
                      'Secure access with Firebase email and password, plus a local-only mode for offline exploration and development.',
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Choose a clean authentication flow below. Auth state persists automatically, and local mode works without a Firebase session.',
                        style: Theme.of(context).textTheme.bodyLarge,
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      GradientButton(
                        label: 'Login',
                        icon: Icons.arrow_forward_rounded,
                        onPressed: isLoading
                            ? null
                            : () => context.go(LoginScreen.routePath),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      OutlinedButton.icon(
                        onPressed: isLoading
                            ? null
                            : () => context.go(SignupScreen.routePath),
                        icon: const Icon(Icons.person_add_alt_1_rounded),
                        label: const Text('Create Account'),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      TextButton(
                        onPressed: isLoading
                            ? null
                            : () {
                                ref
                                    .read(authActionControllerProvider.notifier)
                                    .continueLocally();
                              },
                        child: const Text('Skip & Use Locally'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
