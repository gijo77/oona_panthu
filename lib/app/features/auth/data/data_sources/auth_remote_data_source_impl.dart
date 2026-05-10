import 'package:firebase_auth/firebase_auth.dart' as firebase_auth;

import '../../domain/entities/auth_user.dart';
import 'auth_remote_data_source.dart';

class AuthRemoteDataSourceImpl implements AuthRemoteDataSource {
  AuthRemoteDataSourceImpl(this._auth);

  final firebase_auth.FirebaseAuth _auth;

  @override
  Stream<AuthUser?> get authStateChanges =>
      _auth.authStateChanges().map(_userFromFirebase);

  @override
  AuthUser? get currentUser => _userFromFirebase(_auth.currentUser);

  static AuthUser? _userFromFirebase(firebase_auth.User? user) {
    if (user == null) return null;
    return AuthUser(uid: user.uid, email: user.email);
  }

  @override
  Future<AuthUser> signInWithEmailAndPassword(String email, String password) async {
    final cred = await _auth.signInWithEmailAndPassword(
      email: email,
      password: password,
    );
    final u = cred.user;
    if (u == null) throw Exception('Sign in failed');
    return _userFromFirebase(u)!;
  }

  @override
  Future<AuthUser> createUserWithEmailAndPassword(
      String email, String password) async {
    final cred = await _auth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );
    final u = cred.user;
    if (u == null) throw Exception('Registration failed');
    return _userFromFirebase(u)!;
  }

  @override
  Future<void> signOut() => _auth.signOut();

  @override
  Future<void> sendPasswordResetEmail(String email) =>
      _auth.sendPasswordResetEmail(email: email);
}
