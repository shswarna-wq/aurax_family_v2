import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final GoogleSignIn _googleSignIn = GoogleSignIn();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Google Sign-In Function
  Future<User?> signInWithGoogle() async {
    try {
      // 1. Google Login Popup එක ගන්න
      final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();
      if (googleUser == null) return null; // යූසර් කැන්සල් කළොත්

      // 2. Authentication විස්තර ගන්න
      final GoogleSignInAuthentication googleAuth =
          await googleUser.authentication;

      // 3. Firebase එකට Credentials හදන්න
      final AuthCredential credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      // 4. Firebase එකට ලොග් වෙන්න
      UserCredential userCredential =
          await _auth.signInWithCredential(credential);
      User? user = userCredential.user;

      // 5. ඩේටාබේස් එකට සේව් කරන්න (අලුත් කෙනෙක් නම් විතරයි)
      if (user != null) {
        await _saveUserToFirestore(user);
      }

      return user;
    } catch (e) {
      print("Error during Google Sign-In: $e");
      return null;
    }
  }

  // ඩේටාබේස් එකට සේව් කරන කොටස
  Future<void> _saveUserToFirestore(User user) async {
    final userRef = _firestore.collection('users').doc(user.uid);

    // දැනටමත් මේ යූසර් ඉන්නවද බලනවා
    final docSnapshot = await userRef.get();

    if (!docSnapshot.exists) {
      // අලුත් යූසර් කෙනෙක් නම් විතරක් විස්තර දානවා
      await userRef.set({
        'uid': user.uid,
        'email': user.email,
        'name': user.displayName,
        'photoUrl': user.photoURL,
        'role': 'unknown', // තාම දන්නේ නෑ Parent ද Child ද කියලා
        'createdAt': FieldValue.serverTimestamp(),
        'lastLogin': FieldValue.serverTimestamp(),
      });
    } else {
      // පරණ කෙනෙක් නම් Last Login එක විතරක් අප්ඩේට් කරනවා
      await userRef.update({
        'lastLogin': FieldValue.serverTimestamp(),
      });
    }
  }

  // Sign Out Function
  Future<void> signOut() async {
    await _googleSignIn.signOut();
    await _auth.signOut();
  }
}
