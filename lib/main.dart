import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'core/bootstrap/app_bootstrap.dart';
import 'features/auth/presentation/providers/auth_providers.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final bootstrapResult = await AppBootstrap.initialize();

  runApp(
    ProviderScope(
      overrides: [
        appBootstrapStateProvider.overrideWithValue(
          bootstrapResult.bootstrapState,
        ),
        authRepositoryProvider.overrideWithValue(
          bootstrapResult.authRepository,
        ),
      ],
      child: const RexAuthApp(),
    ),
  );
}
