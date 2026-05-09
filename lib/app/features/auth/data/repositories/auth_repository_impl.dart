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

  static String _message(Object e, StackTrace st) {
    final msg = e.toString();
    if (msg.contains('email-already-in-use')) return 'Email already in use.';
    if (msg.contains('invalid-email')) return 'Invalid email.';
    if (msg.contains('weak-password')) return 'Password is too weak.';
    if (msg.contains('user-not-found') || msg.contains('wrong-password')) {
      return 'Invalid email or password.';
    }
    return msg.length > 80 ? '${msg.substring(0, 80)}...' : msg;
  }
}
