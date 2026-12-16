import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../../core/services/firebase_initializer.dart';
import '../models/app_user_model.dart';

/// Contract for authentication operations.
abstract class AuthRepository {
  AppUserModel? get currentUser;
  Future<AppUserModel?> signInWithGoogle();
  Future<void> signOut();
}

/// Firebase + Google Sign-In implementation of [AuthRepository].
class FirebaseAuthRepository implements AuthRepository {
  FirebaseAuthRepository({
    FirebaseAuth? firebaseAuth,
    GoogleSignIn? googleSignIn,
  })  : _firebaseAuth = firebaseAuth,
        _googleSignIn = googleSignIn;

  final FirebaseAuth? _firebaseAuth;
  final GoogleSignIn? _googleSignIn;

  FirebaseAuth get _auth => _firebaseAuth ?? FirebaseAuth.instance;
  GoogleSignIn get _google => _googleSignIn ?? GoogleSignIn();

  @override
  AppUserModel? get currentUser {
    if (!FirebaseInitializer.isInitialized && _firebaseAuth == null) {
      return null;
    }
    final user = _auth.currentUser;
    if (user == null) return null;
    return AppUserModel(
      uid: user.uid,
      displayName: user.displayName ?? 'Total-X User',
      email: user.email ?? '',
      photoUrl: user.photoURL,
    );
  }

  @override
  Future<AppUserModel?> signInWithGoogle() async {
    final googleUser = await _google.signIn();
    if (googleUser == null) {
      return null;
    }

    final googleAuth = await googleUser.authentication;
    final credential = GoogleAuthProvider.credential(
      accessToken: googleAuth.accessToken,
      idToken: googleAuth.idToken,
    );

    final userCredential = await _auth.signInWithCredential(credential);
    final user = userCredential.user;
    if (user == null) return null;

    return AppUserModel(
      uid: user.uid,
      displayName: user.displayName ?? googleUser.displayName ?? 'Total-X User',
      email: user.email ?? googleUser.email,
      photoUrl: user.photoURL ?? googleUser.photoUrl,
    );
  }

  @override
  Future<void> signOut() async {
    await _google.signOut();
    await _auth.signOut();
  }
}

/// Local fallback repository used when Firebase platform config is absent.
class LocalDemoAuthRepository implements AuthRepository {
  AppUserModel? _currentUser;

  @override
  AppUserModel? get currentUser => _currentUser;

  Future<AppUserModel> signInWithAccount(AppUserModel account) async {
    await Future<void>.delayed(const Duration(milliseconds: 250));
    _currentUser = account;
    return account;
  }

  @override
  Future<AppUserModel?> signInWithGoogle() async {
    return signInWithAccount(
      const AppUserModel(
        uid: 'demo-user-1',
        displayName: 'Jaseel Rahman',
        email: 'jaseel@example.com',
      ),
    );
  }

  @override
  Future<void> signOut() async {
    _currentUser = null;
  }
}
