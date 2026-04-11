import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../data/datasources/local_session_data_source.dart';
import '../../data/repositories/firebase_auth_repository.dart';
import '../../domain/repositories/auth_repository.dart';

final appBootstrapStateProvider = Provider<AppBootstrapState>(
  (ref) => const AppBootstrapState(firebaseEnabled: false),
);

class AppBootstrapState {
  const AppBootstrapState({required this.firebaseEnabled, this.firebaseError});

  final bool firebaseEnabled;
  final String? firebaseError;
}

class AppBootstrapResult {
  const AppBootstrapResult({
    required this.bootstrapState,
    required this.authRepository,
  });

  final AppBootstrapState bootstrapState;
  final AuthRepository authRepository;
}

class AppBootstrap {
  const AppBootstrap._();

  static Future<AppBootstrapResult> initialize() async {
    var firebaseEnabled = false;
    String? firebaseError;

    try {
      await Firebase.initializeApp();
      firebaseEnabled = true;
    } on Exception catch (error) {
      firebaseError = error.toString();
    }

    final preferences = await SharedPreferences.getInstance();
    final localSessionDataSource = LocalSessionDataSource(preferences);
    final authRepository = await FirebaseAuthRepository.create(
      firebaseAuth: firebaseEnabled ? FirebaseAuth.instance : null,
      firebaseEnabled: firebaseEnabled,
      localSessionDataSource: localSessionDataSource,
    );

    return AppBootstrapResult(
      bootstrapState: AppBootstrapState(
        firebaseEnabled: firebaseEnabled,
        firebaseError: firebaseError,
      ),
      authRepository: authRepository,
    );
  }
}
