import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../domain/booking.dart';

class FirebaseSession {
  FirebaseSession(this._auth, this._db);

  final FirebaseAuth _auth;
  final FirebaseFirestore _db;

  Stream<User?> watchAccount() => _auth.authStateChanges();

  Stream<Student?> watchStudent(String uid) =>
      _db.collection('users').doc(uid).snapshots().map((doc) {
        final data = doc.data();
        if (data == null) return null;
        return Student(uid, data['name'] as String, data['role'] == 'admin');
      });

  Future<void> authenticate({
    required String email,
    required String password,
    String? name,
  }) async {
    if (name == null) {
      await _auth.signInWithEmailAndPassword(email: email, password: password);
      return;
    }
    await _auth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );
    await saveProfile(name);
  }

  /// Also used to resume signup if profile creation was interrupted.
  Future<void> saveProfile(String name) async {
    final user = _auth.currentUser!;
    final reference = _db.collection('users').doc(user.uid);
    await _db.runTransaction((transaction) async {
      final profile = await transaction.get(reference);
      if (profile.exists) return;
      transaction.set(reference, {
        'uid': user.uid,
        'name': name.trim(),
        'email': user.email,
        'role': 'student',
      });
    });
  }

  Future<void> signOut() => _auth.signOut();
}
