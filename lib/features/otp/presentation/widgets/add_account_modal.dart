import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/auth_card.dart';
import '../../../../core/widgets/gradient_button.dart';
import '../../../../core/widgets/rounded_input_field.dart';
import '../../domain/exceptions/otp_scan_failure.dart';
import '../providers/otp_entries_provider.dart';

Future<void> showAddAccountModal(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (context) => const _AddAccountModal(),
  );
}

class _AddAccountModal extends ConsumerStatefulWidget {
  const _AddAccountModal();

  @override
  ConsumerState<_AddAccountModal> createState() => _AddAccountModalState();
}

class _AddAccountModalState extends ConsumerState<_AddAccountModal> {
  final _serviceController = TextEditingController();
  final _emailController = TextEditingController();
  final _secretController = TextEditingController();

  String? _serviceError;
  String? _emailError;
  String? _secretError;
  bool _isSaving = false;

  @override
  void dispose() {
    _serviceController.dispose();
    _emailController.dispose();
    _secretController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: AuthCard(
            title: 'Add Account',
            subtitle: 'Enter your service, email, and Base32 secret key.',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                RoundedInputField(
                  controller: _serviceController,
                  label: 'Service name',
                  hintText: 'GitHub',
                  enabled: !_isSaving,
                  errorText: _serviceError,
                  onChanged: (_) {
                    if (_serviceError != null) {
                      setState(() => _serviceError = null);
                    }
                  },
                ),
                const SizedBox(height: AppSpacing.sm),
                RoundedInputField(
                  controller: _emailController,
                  label: 'Email',
                  hintText: 'name@example.com',
                  keyboardType: TextInputType.emailAddress,
                  enabled: !_isSaving,
                  errorText: _emailError,
                  onChanged: (_) {
                    if (_emailError != null) {
                      setState(() => _emailError = null);
                    }
                  },
                ),
                const SizedBox(height: AppSpacing.sm),
                RoundedInputField(
                  controller: _secretController,
                  label: 'Secret key',
                  hintText: 'JBSWY3DPEHPK3PXP',
                  enabled: !_isSaving,
                  errorText: _secretError,
                  onChanged: (_) {
                    if (_secretError != null) {
                      setState(() => _secretError = null);
                    }
                  },
                ),
                const SizedBox(height: AppSpacing.md),
                GradientButton(
                  label: 'Save Account',
                  isLoading: _isSaving,
                  onPressed: _isSaving ? null : _submit,
                ),
                const SizedBox(height: AppSpacing.sm),
                TextButton(
                  onPressed: _isSaving
                      ? null
                      : () => Navigator.of(context).pop(),
                  child: const Text('Cancel'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _submit() async {
    final validator = ref.read(base32SecretValidatorProvider);
    final serviceName = _serviceController.text.trim();
    final email = _emailController.text.trim();
    final secret = _secretController.text.trim();

    setState(() {
      _serviceError = serviceName.isEmpty ? 'Service name is required.' : null;
      _emailError = email.isEmpty ? 'Email is required.' : null;
      _secretError = secret.isEmpty
          ? 'Secret key is required.'
          : (!validator.isValid(secret)
                ? 'Enter a valid Base32 secret key.'
                : null);
    });

    if (_serviceError != null || _emailError != null || _secretError != null) {
      return;
    }

    setState(() => _isSaving = true);

    try {
      await ref
          .read(otpAccountsControllerProvider.notifier)
          .addManual(issuer: serviceName, accountName: email, secret: secret);

      if (!mounted) {
        return;
      }

      Navigator.of(context).pop();
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text('Added $serviceName for $email.')),
        );
    } on OtpScanFailure catch (error) {
      setState(() => _isSaving = false);
      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(error.message)));
    } on Exception {
      setState(() => _isSaving = false);
      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text(
              'Unable to save this account right now. Check ENV_KEY and try again.',
            ),
          ),
        );
    }
  }
}
