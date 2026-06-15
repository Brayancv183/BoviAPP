// ─────────────────────────────────────────────────────────────
// auth_service.dart
// ─────────────────────────────────────────────────────────────
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  Future<AppUser?> registerWithEmail(String email, String password, String name, UserRole role) async {
    try {
      final result = await _auth.createUserWithEmailAndPassword(email: email, password: password);
      final user = result.user;
      if (user != null) {
        final appUser = AppUser(id: user.uid, name: name, email: email, role: role, createdAt: DateTime.now());
        await _db.collection('users').doc(user.uid).set(appUser.toMap());
        await user.sendEmailVerification();
        return appUser;
      }
      return null;
    } catch (e) { return null; }
  }

  Future<AppUser?> signInWithEmail(String email, String password) async {
    try {
      final result = await _auth.signInWithEmailAndPassword(email: email, password: password);
      final user = result.user;
      if (user != null) {
        final doc = await _db.collection('users').doc(user.uid).get();
        if (doc.exists) return AppUser.fromMap(user.uid, doc.data()!);
        final appUser = AppUser(id: user.uid, name: email.split('@')[0], email: email, role: UserRole.trabajador, createdAt: DateTime.now());
        await _db.collection('users').doc(user.uid).set(appUser.toMap());
        return appUser;
      }
      return null;
    } catch (e) { return null; }
  }

  Future<void> signOut() => _auth.signOut();
  User? get currentUser => _auth.currentUser;
  Future<void> reloadUser() async => _auth.currentUser?.reload();
  bool isEmailVerified() => _auth.currentUser?.emailVerified ?? false;
  Future<void> sendEmailVerification() async => _auth.currentUser?.sendEmailVerification();

  Future<AppUser?> getCurrentUserData() async {
    final user = currentUser;
    if (user == null) return null;
    final doc = await _db.collection('users').doc(user.uid).get();
    if (doc.exists) return AppUser.fromMap(user.uid, doc.data()!);
    return null;
  }

  Stream<List<AppUser>> getAllUsers() {
    return _db.collection('users').snapshots().map((s) =>
        s.docs.map((d) => AppUser.fromMap(d.id, d.data())).toList());
  }
}
