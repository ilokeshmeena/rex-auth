import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../domain/entities/auth_user.dart';
import '../../../../domain/exceptions/auth_failure.dart';
import '../../../../domain/repositories/auth_repository.dart';

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  throw UnimplementedError(
    'authRepositoryProvider must be overridden at app startup.',
  );
});

final authStateChangesProvider = StreamProvider<AuthUser?>((ref) {
  final repository = ref.watch(authRepositoryProvider);
  return repository.authStateChanges();
});

final authCurrentUserProvider = Provider<AuthUser?>(
  (ref) => ref.watch(authStateChangesProvider).valueOrNull,
);

final authStateProvider = Provider<AuthUser?>((ref) {
  final user = ref.watch(authCurrentUserProvider);
  if (user == null || user.isLocal) {
    return null;
  }

  return user;
});

final authActionIsLoadingProvider = Provider<bool>(
  (ref) => ref.watch(
    authActionControllerProvider.select((state) => state.isLoading),
  ),
);

final authActionControllerProvider =
    AsyncNotifierProvider<AuthActionController, void>(AuthActionController.new);

final authRouterNotifierProvider = Provider<AuthRouterNotifier>((ref) {
  final repository = ref.watch(authRepositoryProvider);
  final notifier = AuthRouterNotifier(repository);
  ref.onDispose(notifier.dispose);
  return notifier;
});

class AuthActionController extends AsyncNotifier<void> {
  @override
  FutureOr<void> build() {}

  Future<void> signIn({required String email, required String password}) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      _validateCredentials(email: email, password: password);
      await ref
          .read(authRepositoryProvider)
          .signInWithEmailPassword(email: email, password: password);
    });
  }

  Future<void> signUp({required String email, required String password}) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      _validateCredentials(email: email, password: password);
      await ref
          .read(authRepositoryProvider)
          .signUpWithEmailPassword(email: email, password: password);
    });
  }

  Future<void> continueLocally() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      await ref.read(authRepositoryProvider).continueLocally();
    });
  }

  Future<void> signOut() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      await ref.read(authRepositoryProvider).signOut();
    });
  }

  String? mapErrorMessage(Object error) {
    if (error is AuthFailure) {
      return error.message;
    }

    return 'Something went wrong. Please try again.';
  }

  void _validateCredentials({required String email, required String password}) {
    if (email.trim().isEmpty || password.isEmpty) {
      throw const AuthFailure('Enter both email and password.');
    }
  }
}

class AuthRouterNotifier extends ChangeNotifier {
  AuthRouterNotifier(this._repository) {
    _subscription = _repository.authStateChanges().listen((_) {
      notifyListeners();
    });
  }

  final AuthRepository _repository;
  StreamSubscription<AuthUser?>? _subscription;

  AuthUser? get currentUser => _repository.currentUser;

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
