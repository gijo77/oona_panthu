import '../../../../core/result/result.dart';
import '../../domain/entities/auth_user.dart';
import '../../domain/repositories/auth_repository.dart';
import '../data_sources/auth_remote_data_source.dart';

class AuthRepositoryImpl implements AuthRepository {
  AuthRepositoryImpl(this._dataSource);

  final AuthRemoteDataSource _dataSource;

  @override
  Stream<AuthUser?> get authStateChanges => _dataSource.authStateChanges;

  @override
  AuthUser? get currentUser => _dataSource.currentUser;

  @override
  Future<Result<AuthUser>> signInWithEmailAndPassword(
      String email, String password) async {
    try {
      final user = await _dataSource.signInWithEmailAndPassword(email, password);
      return Success(user);
    } catch (e, st) {
      return Failure(_message(e, st));
    }
  }

  @override
  Future<Result<AuthUser>> createUserWithEmailAndPassword(
      String email, String password) async {
    try {
      final user =
          await _dataSource.createUserWithEmailAndPassword(email, password);
      return Success(user);
    } catch (e, st) {
      return Failure(_message(e, st));
    }
  }

  @override
  Future<void> signOut() => _dataSource.signOut();

  @override
  Future<Result<void>> sendPasswordResetEmail(String email) async {
    try {
      await _dataSource.sendPasswordResetEmail(email);
      return const Success(null);
    } catch (e, st) {
      return Failure(_message(e, st));
    }
  }

  static String _message(Object e, StackTrace st) {
    final msg = e.toString();
    if (msg.contains('email-already-in-use')) return 'This email is already registered.';
    if (msg.contains('weak-password')) return 'Password is too weak. Use at least 6 characters.';
    if (msg.contains('user-not-found') ||
        msg.contains('wrong-password') ||
        msg.contains('invalid-credential')) {
      return 'Incorrect email or password. Please try again.';
    }
    if (msg.contains('invalid-email')) return 'Please enter a valid email address.';
    if (msg.contains('too-many-requests')) return 'Too many attempts. Please try again later.';
    if (msg.contains('network-request-failed')) return 'No internet connection. Please check your network.';
    if (msg.contains('user-disabled')) return 'This account has been disabled. Contact support.';
    return 'Something went wrong. Please try again.';
  }
}
