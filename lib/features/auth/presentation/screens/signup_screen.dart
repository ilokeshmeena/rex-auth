import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/app_background.dart';
import '../../../../core/widgets/auth_card.dart';
import '../../../../core/widgets/gradient_button.dart';
import '../../../../core/widgets/rounded_input_field.dart';
import '../../../../core/widgets/status_banner.dart';
import '../providers/auth_providers.dart';
import 'login_screen.dart';

class SignupScreen extends ConsumerStatefulWidget {
  const SignupScreen({super.key});

  static const routeName = 'signup';
  static const routePath = '/signup';

  @override
  ConsumerState<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends ConsumerState<SignupScreen> {
  static const _demoTotpSecret = 'JBSWY3DPEHPK3PXP';

  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  String? _inlineError;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<AsyncValue<void>>(authActionControllerProvider, (
      previous,
      next,
    ) {
      next.whenOrNull(
        error: (error, stackTrace) {
          final message = ref
              .read(authActionControllerProvider.notifier)
              .mapErrorMessage(error);
          setState(() => _inlineError = message ?? 'Sign up failed.');
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(
              SnackBar(content: Text(message ?? 'Sign up failed.')),
            );
        },
      );
    });

    final isLoading = ref.watch(authActionIsLoadingProvider);

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(title: const Text('Create Account')),
      body: AppBackground(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: AuthCard(
                eyebrow: 'Email signup',
                title: 'Create your account',
                subtitle:
                    'This connects to Firebase Auth using email and password only. No extra business logic is added yet.',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 240),
                      child: _inlineError == null
                          ? const SizedBox.shrink()
                          : Padding(
                              key: ValueKey(_inlineError),
                              padding: const EdgeInsets.only(
                                bottom: AppSpacing.md,
                              ),
                              child: StatusBanner(message: _inlineError!),
                            ),
                    ),
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 220),
                      child: isLoading
                          ? const Padding(
                              padding: EdgeInsets.only(bottom: AppSpacing.md),
                              child: LinearProgressIndicator(),
                            )
                          : const SizedBox.shrink(),
                    ),
                    RoundedInputField(
                      controller: _emailController,
                      label: 'Email',
                      hintText: 'name@rexvit.com',
                      keyboardType: TextInputType.emailAddress,
                      enabled: !isLoading,
                      prefixIcon: const Icon(Icons.mail_outline_rounded),
                      onChanged: (_) {
                        if (_inlineError != null) {
                          setState(() => _inlineError = null);
                        }
                      },
                    ),
                    const SizedBox(height: AppSpacing.md),
                    RoundedInputField(
                      controller: _passwordController,
                      label: 'Password',
                      hintText: 'At least 6 characters',
                      obscureText: true,
                      enabled: !isLoading,
                      prefixIcon: const Icon(Icons.lock_outline_rounded),
                      onChanged: (_) {
                        if (_inlineError != null) {
                          setState(() => _inlineError = null);
                        }
                      },
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    const OTPText(secret: _demoTotpSecret, showProgress: true),
                    const SizedBox(height: AppSpacing.lg),
                    GradientButton(
                      label: 'Create Account',
                      icon: Icons.person_add_alt_1_rounded,
                      isLoading: isLoading,
                      onPressed: isLoading
                          ? null
                          : () {
                              ref
                                  .read(authActionControllerProvider.notifier)
                                  .signUp(
                                    email: _emailController.text,
                                    password: _passwordController.text,
                                  );
                            },
                    ),
                    const SizedBox(height: AppSpacing.md),
                    TextButton(
                      onPressed: isLoading
                          ? null
                          : () => context.go(LoginScreen.routePath),
                      child: const Text('Already have an account? Log in'),
                    ),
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
    );
  }
}
