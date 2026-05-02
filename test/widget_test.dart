import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rexauth/app.dart';
import 'package:rexauth/core/security/security_providers.dart';
import 'package:rexauth/domain/entities/auth_user.dart';
import 'package:rexauth/domain/repositories/auth_repository.dart';
import 'package:rexauth/features/auth/presentation/providers/auth_providers.dart';
import 'package:rexauth/features/onboarding/presentation/screens/onboarding_screen.dart';
import 'package:rexauth/features/settings/presentation/screens/settings_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets(
    'local auth flow, navigation, theme switching, and sign-in prompt work',
    (tester) async {
      final repository = _FakeAuthRepository();
      SharedPreferences.setMockInitialValues({});
      final preferences = await SharedPreferences.getInstance();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authRepositoryProvider.overrideWithValue(repository),
            sharedPreferencesProvider.overrideWithValue(preferences),
            environmentKeyProvider.overrideWithValue('test-env-key'),
          ],
          child: const RexAuthApp(),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.byType(OnboardingScreen), findsOneWidget);

      await tester.tap(find.text('Skip & Use Locally'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Local'), findsOneWidget);

      await tester.tap(find.text('Settings'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.byType(SettingsScreen), findsOneWidget);

      final materialApp = tester.widget<MaterialApp>(find.byType(MaterialApp));
      expect(materialApp.themeMode, ThemeMode.system);

      await tester.tap(find.byType(Switch));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      final updatedMaterialApp = tester.widget<MaterialApp>(
        find.byType(MaterialApp),
      );
      expect(updatedMaterialApp.themeMode, ThemeMode.dark);

      expect(find.text('Not signed in'), findsOneWidget);
      expect(find.text('Sign in to sync across devices'), findsOneWidget);
    },
  );
}

class _FakeAuthRepository implements AuthRepository {
  final _controller = StreamController<AuthUser?>.broadcast();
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
  }) async {
    final user = AuthUser(id: 'firebase-user', email: email);
    _currentUser = user;
    _controller.add(user);
    return user;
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
