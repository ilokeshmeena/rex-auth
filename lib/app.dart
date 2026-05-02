import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/theme_mode_controller.dart';
import 'features/auth/presentation/providers/auth_providers.dart';
import 'features/otp/presentation/providers/otp_entries_provider.dart';
import 'features/otp/presentation/providers/otp_sync_providers.dart';

class RexAuthApp extends ConsumerWidget {
  const RexAuthApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(connectivityRetryBridgeProvider);
    ref.listen(authStateChangesProvider, (_, __) {
      ref
          .read(otpAccountsControllerProvider.notifier)
          .hydrate(ref.read(authRepositoryProvider).currentUser);
    });

    final router = ref.watch(appRouterProvider);
    final themeMode = ref.watch(themeModeProvider);

    return MaterialApp.router(
      title: 'RexAuth',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: themeMode,
      routerConfig: router,
    );
  }
}
