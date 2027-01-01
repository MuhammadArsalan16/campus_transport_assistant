import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

import '../firebase_options.dart';

class AuthService {
  static bool ready = false;
  static FirebaseAuth get auth => FirebaseAuth.instance;
  static String get uid => ready ? (auth.currentUser?.uid ?? 'local') : 'local';

  static Future<void> initialize() async {
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.linux) return;
    try {
      final options = DefaultFirebaseOptions.currentPlatform;
      if (options.apiKey == 'PLACEHOLDER') return;
      await Firebase.initializeApp(options: options);
      ready = true;
    } catch (e) {
      debugPrint('Firebase unavailable: $e');
    }
  }

  static Future<void> submit(
    String email,
    String password,
    bool register,
  ) async {
    email = email.trim();
    if (register) {
      final result = await auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      await FirebaseFirestore.instance
          .collection('users')
          .doc(result.user!.uid)
          .set({
            'email': email,
            'role': 'student',
            'createdAt': FieldValue.serverTimestamp(),
          });
    } else {
      await auth.signInWithEmailAndPassword(email: email, password: password);
    }
  }

  static Stream<String> roleStream(String uid) async* {
    try {
      final doc = FirebaseFirestore.instance.collection('users').doc(uid);
      await for (final snapshot in doc.snapshots(
        includeMetadataChanges: true,
      )) {
        final verified =
            !snapshot.metadata.isFromCache &&
            !snapshot.metadata.hasPendingWrites;
        yield verified && snapshot.data()?['role'] == 'admin'
            ? 'admin'
            : 'student';
      }
    } catch (_) {
      yield 'student';
    }
  }

  static Future<void> logout() => auth.signOut();
}
