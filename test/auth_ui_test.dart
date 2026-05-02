import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rexauth/core/widgets/gradient_button.dart';
import 'package:rexauth/core/widgets/status_banner.dart';
import 'package:rexauth/domain/entities/auth_user.dart';
import 'package:rexauth/domain/exceptions/auth_failure.dart';
import 'package:rexauth/domain/repositories/auth_repository.dart';
import 'package:rexauth/features/auth/presentation/providers/auth_providers.dart';
import 'package:rexauth/features/auth/presentation/screens/login_screen.dart';

void main() {
  testWidgets('login screen shows inline error state', (tester) async {
    final repository = _ControllableAuthRepository();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [authRepositoryProvider.overrideWithValue(repository)],
        child: const MaterialApp(home: LoginScreen()),
      ),
    );

    await tester.enterText(find.byType(TextField).first, 'demo@example.com');
    await tester.enterText(find.byType(TextField).last, 'secret123');
    await tester.ensureVisible(find.byType(GradientButton));
    await tester.tap(find.byType(GradientButton), warnIfMissed: false);
    await tester.pump();

    repository.failSignIn();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 260));

    expect(find.byType(StatusBanner), findsOneWidget);
    expect(find.text('Invalid email or password.'), findsWidgets);
  });

  testWidgets('login screen shows loading indicator while submitting', (
    tester,
  ) async {
    final repository = _ControllableAuthRepository();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [authRepositoryProvider.overrideWithValue(repository)],
        child: const MaterialApp(home: LoginScreen()),
      ),
    );

    await tester.enterText(find.byType(TextField).first, 'demo@example.com');
    await tester.enterText(find.byType(TextField).last, 'secret123');
    await tester.ensureVisible(find.byType(GradientButton));
    await tester.tap(find.byType(GradientButton), warnIfMissed: false);
    await tester.pump();

    expect(find.byType(LinearProgressIndicator), findsWidgets);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    repository.completeSignIn();
    await tester.pump();
  });
}

class _ControllableAuthRepository implements AuthRepository {
  final _controller = StreamController<AuthUser?>.broadcast();
  Completer<AuthUser>? _signInCompleter;
  AuthUser? _currentUser;

  @override
  AuthUser? get currentUser => _currentUser;

  @override
  Stream<AuthUser?> authStateChanges() async* {
    yield _currentUser;
    yield* _controller.stream;
  }

  @override
  Future<AuthUser> continueLocally() async {
    const user = AuthUser(id: 'local-user', email: 'Local Mode', isLocal: true);
    _currentUser = user;
    _controller.add(user);
    return user;
  }

  @override
  Future<AuthUser> signInWithEmailPassword({
    required String email,
    required String password,
  }) {
    _signInCompleter = Completer<AuthUser>();
    return _signInCompleter!.future;
  }

  void failSignIn() {
    _signInCompleter?.completeError(
      const AuthFailure('Invalid email or password.'),
    );
  }

  void completeSignIn() {
    final user = const AuthUser(id: 'firebase-user', email: 'demo@example.com');
    _currentUser = user;
    _signInCompleter?.complete(user);
    _controller.add(user);
  }

  @override
  Future<void> signOut() async {
    _currentUser = null;
    _controller.add(null);
  }

  @override
  Future<AuthUser> signUpWithEmailPassword({
    required String email,
    required String password,
  }) async {
    final user = AuthUser(id: 'firebase-user', email: email);
    _currentUser = user;
    _controller.add(user);
    return user;
  }
}
