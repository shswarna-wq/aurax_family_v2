import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final GoogleSignIn _googleSignIn = GoogleSignIn();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // 🔥 1. Admin Login (Google) - පවුල ආරම්භ කරන කෙනාට (Create Family)
  Future<User?> createFamilyWithGoogle() async {
    try {
      // 1. Google Popup එක ඕපන් කරනවා
      final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();
      if (googleUser == null) return null; // යූසර් කැන්සල් කළොත්

      // 2. Auth Tokens ගන්නවා
      final GoogleSignInAuthentication googleAuth =
          await googleUser.authentication;
      final AuthCredential credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      // 3. Firebase එකට Sign In වෙනවා
      // (මෙතනදී කලින් Anonymous හිටියා නම් Link කරන්නත් පුළුවන්, දැනට කෙලින්ම Sign In වෙමු)
      UserCredential result = await _auth.signInWithCredential(credential);
      return result.user;
    } catch (e) {
      print("Google Login Error: $e");
      return null;
    }
  }

  // 🔥 2. Member Join (Code Only) - කෝඩ් එකෙන් එන අයට (Join Family)
  // මෙයාට අපි Anonymous Account එකක් හදනවා.
  Future<User?> joinWithCode(String familyCode) async {
    try {
      // 1. ඉස්සෙල්ලාම බලනවා මේ කෝඩ් එක ඇත්තටම තියෙනවද කියලා
      final QuerySnapshot result = await _firestore
          .collection('users')
          .where('familyCode', isEqualTo: familyCode)
          .limit(1)
          .get();

      if (result.docs.isEmpty) {
        print("Code not found!");
        return null; // කෝඩ් එක වැරදියි
      }

      // 2. කෝඩ් එක හරි නම්, Anonymous Sign In වෙනවා
      UserCredential userCredential = await _auth.signInAnonymously();

      // 3. User Profile එකේ මූලික දත්ත සේව් කරනවා (කෝඩ් එක මතක තියාගන්න)
      // මේක වැදගත්: මෙතනදී අපි 'familyCode' එක සේව් කරනවා, එතකොට Role Selection එකේදී මේක ගන්න පුළුවන්.
      await _firestore.collection('users').doc(userCredential.user!.uid).set({
        'uid': userCredential.user!.uid,
        'familyCode': familyCode, // පවුලේ කෝඩ් එක
        'isAnonymous': true,
        'createdAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      return userCredential.user;
    } catch (e) {
      print("Code Join Error: $e");
      return null;
    }
  }

  // සාමාන්‍ය Google Sign In (කලින් තිබ්බ එක - අවශ්‍ය නම් විතරක් තියාගන්න)
  Future<User?> signInWithGoogle() async {
    return createFamilyWithGoogle(); // දැන් දෙකම එකයි
  }

  // Logout
  Future<void> signOut() async {
    await _googleSignIn.signOut();
    await _auth.signOut();
  }
}
