import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';

import '../../domain/entities/auth_user.dart';
import '../../domain/exceptions/auth_failure.dart';
import '../../domain/repositories/auth_repository.dart';
import '../datasources/local_session_data_source.dart';

class FirebaseAuthRepository implements AuthRepository {
  FirebaseAuthRepository._({
    required FirebaseAuth? firebaseAuth,
    required bool firebaseEnabled,
    required LocalSessionDataSource localSessionDataSource,
  }) : _firebaseAuth = firebaseAuth,
       _firebaseEnabled = firebaseEnabled,
       _localSessionDataSource = localSessionDataSource;

  final FirebaseAuth? _firebaseAuth;
  final bool _firebaseEnabled;
  final LocalSessionDataSource _localSessionDataSource;
  final StreamController<AuthUser?> _authStateController =
      StreamController<AuthUser?>.broadcast();

  StreamSubscription<User?>? _firebaseSubscription;
  AuthUser? _currentUser;

  static Future<FirebaseAuthRepository> create({
    required FirebaseAuth? firebaseAuth,
    required bool firebaseEnabled,
    required LocalSessionDataSource localSessionDataSource,
  }) async {
    final repository = FirebaseAuthRepository._(
      firebaseAuth: firebaseAuth,
      firebaseEnabled: firebaseEnabled,
      localSessionDataSource: localSessionDataSource,
    );

    await repository._initialize();
    return repository;
  }

  @override
  AuthUser? get currentUser => _currentUser;

  @override
  Stream<AuthUser?> authStateChanges() async* {
    yield _currentUser;
    yield* _authStateController.stream;
  }

  @override
  Future<AuthUser> continueLocally() async {
    await _localSessionDataSource.setUseLocally(true);
    final localUser = const AuthUser(
      id: 'local-user',
      email: 'Local Mode',
      isLocal: true,
    );
    _emit(localUser);
    return localUser;
  }

  @override
  Future<AuthUser> signInWithEmailPassword({
    required String email,
    required String password,
  }) async {
    _ensureFirebaseEnabled();
    await _localSessionDataSource.clear();

    try {
      final credential = await _firebaseAuth!.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final user = _mapFirebaseUser(credential.user);
      _emit(user);
      return user;
    } on FirebaseAuthException catch (error) {
      throw AuthFailure(_mapFirebaseAuthException(error));
    } on Exception {
      throw const AuthFailure(
        'Unable to sign in right now. Check your connection and try again.',
      );
    }
  }

  @override
  Future<AuthUser> signUpWithEmailPassword({
    required String email,
    required String password,
  }) async {
    _ensureFirebaseEnabled();
    await _localSessionDataSource.clear();

    try {
      final credential = await _firebaseAuth!.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final user = _mapFirebaseUser(credential.user);
      _emit(user);
      return user;
    } on FirebaseAuthException catch (error) {
      throw AuthFailure(_mapFirebaseAuthException(error));
    } on Exception {
      throw const AuthFailure(
        'Unable to create your account right now. Check your connection and try again.',
      );
    }
  }

  @override
  Future<void> signOut() async {
    await _localSessionDataSource.clear();
    await _firebaseSubscription?.cancel();

    if (_firebaseEnabled) {
      await _firebaseAuth!.signOut();
      _listenToFirebaseAuthChanges();
    }

    _emit(null);
  }

  Future<void> _initialize() async {
    final firebaseUser = _firebaseEnabled ? _firebaseAuth!.currentUser : null;
    final localSession = _localSessionDataSource.isUsingLocally;

    _currentUser = firebaseUser != null
        ? _mapFirebaseUser(firebaseUser)
        : (localSession
              ? const AuthUser(
                  id: 'local-user',
                  email: 'Local Mode',
                  isLocal: true,
                )
              : null);

    _listenToFirebaseAuthChanges();
  }

  void _listenToFirebaseAuthChanges() {
    if (!_firebaseEnabled) {
      return;
    }

    _firebaseSubscription?.cancel();
    _firebaseSubscription = _firebaseAuth!.authStateChanges().listen((
      user,
    ) async {
      if (user != null) {
        await _localSessionDataSource.clear();
        _emit(_mapFirebaseUser(user));
        return;
      }

      if (_localSessionDataSource.isUsingLocally) {
        _emit(
          const AuthUser(id: 'local-user', email: 'Local Mode', isLocal: true),
        );
        return;
      }

      _emit(null);
    });
  }

  void _ensureFirebaseEnabled() {
    if (!_firebaseEnabled || _firebaseAuth == null) {
      throw const AuthFailure(
        'Firebase Auth is not configured for this platform yet. Use local mode or finish Firebase setup.',
      );
    }
  }

  AuthUser _mapFirebaseUser(User? user) {
    if (user == null) {
      throw const AuthFailure('No authenticated user was returned.');
    }

    return AuthUser(id: user.uid, email: user.email);
  }

  String _mapFirebaseAuthException(FirebaseAuthException error) {
    switch (error.code) {
      case 'invalid-email':
        return 'Enter a valid email address.';
      case 'invalid-credential':
      case 'wrong-password':
      case 'user-not-found':
        return 'Invalid email or password.';
      case 'email-already-in-use':
        return 'That email is already registered.';
      case 'weak-password':
        return 'Use a stronger password with at least 6 characters.';
      case 'network-request-failed':
        return 'Network error. Check your internet connection and try again.';
      case 'too-many-requests':
        return 'Too many attempts. Please wait a moment and try again.';
      default:
        return error.message ?? 'Authentication failed. Please try again.';
    }
  }

  void _emit(AuthUser? user) {
    _currentUser = user;
    _authStateController.add(user);
  }
}
