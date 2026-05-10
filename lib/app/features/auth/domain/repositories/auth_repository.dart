import '../entities/auth_user.dart';
import '../../../../core/result/result.dart';

abstract interface class AuthRepository {
  Stream<AuthUser?> get authStateChanges;
  AuthUser? get currentUser;
  Future<Result<AuthUser>> signInWithEmailAndPassword(String email, String password);
  Future<Result<AuthUser>> createUserWithEmailAndPassword(String email, String password);
  Future<void> signOut();
  Future<Result<void>> sendPasswordResetEmail(String email);
}
