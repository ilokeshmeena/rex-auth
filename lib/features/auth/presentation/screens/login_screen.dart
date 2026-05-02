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
import 'signup_screen.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  static const routeName = 'login';
  static const routePath = '/login';

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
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
          setState(() => _inlineError = message ?? 'Login failed.');
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(SnackBar(content: Text(message ?? 'Login failed.')));
        },
      );
    });

    final isLoading = ref.watch(authActionIsLoadingProvider);

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(title: const Text('Login')),
      body: AppBackground(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: AuthCard(
                eyebrow: 'Member access',
                title: 'Sign in to continue',
                subtitle:
                    'Sign in with your email and password, or continue in local mode without remote authentication.',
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
                      prefixIcon: const Icon(Icons.alternate_email_rounded),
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
                      hintText: 'Enter your password',
                      obscureText: true,
                      enabled: !isLoading,
                      prefixIcon: const Icon(Icons.lock_outline_rounded),
                      onChanged: (_) {
                        if (_inlineError != null) {
                          setState(() => _inlineError = null);
                        }
                      },
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    const Align(
                      alignment: Alignment.centerLeft,
                      child: OTPText(
                        secret: _demoTotpSecret,
                        showProgress: true,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    GradientButton(
                      label: 'Login',
                      icon: Icons.arrow_forward_rounded,
                      isLoading: isLoading,
                      onPressed: isLoading
                          ? null
                          : () {
                              ref
                                  .read(authActionControllerProvider.notifier)
                                  .signIn(
                                    email: _emailController.text,
                                    password: _passwordController.text,
                                  );
                            },
                    ),
                    const SizedBox(height: AppSpacing.md),
                    TextButton(
                      onPressed: isLoading
                          ? null
                          : () => context.go(SignupScreen.routePath),
                      child: const Text('Create a new account'),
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
