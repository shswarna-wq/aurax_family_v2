import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_sign_in/google_sign_in.dart';
import '../../core/app_colors.dart';
import 'role_selection_screen.dart'; // Next Screen

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController _codeController = TextEditingController();
  bool _isLoading = false;

  // 🔴 1. ADMIN LOGIN (Starts with Google - Secure Backup)
  Future<void> _startNewFamily() async {
    setState(() => _isLoading = true);
    try {
      final GoogleSignInAccount? googleUser = await GoogleSignIn().signIn();
      if (googleUser == null) {
        setState(() => _isLoading = false);
        return;
      }

      final GoogleSignInAuthentication googleAuth =
          await googleUser.authentication;
      final AuthCredential credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      // Sign in to Firebase
      UserCredential userCred =
          await FirebaseAuth.instance.signInWithCredential(credential);

      if (userCred.user != null) {
        if (mounted) {
          // Admin Mode = Create
          Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                  builder: (_) =>
                      const RoleSelectionScreen(isJoinMode: false)));
        }
      }
    } catch (e) {
      _showError("Login Error: $e");
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // 🟢 2. MEMBER LOGIN (Code Only - Anonymous / Direct Entry)
  Future<void> _joinWithCode() async {
    String inputCode = _codeController.text.trim();
    if (inputCode.length < 6) {
      return _showError("Please enter a valid 6-digit code.");
    }

    setState(() => _isLoading = true);

    try {
      // Step A: කෝඩ් එක ඇත්තටම තියෙනවද කියලා බලනවා (Security Check)
      final querySnapshot = await FirebaseFirestore.instance
          .collection('users')
          .where('familyCode', isEqualTo: inputCode)
          .where('role',
              isEqualTo: 'admin') // Admin කෙනෙක් ඉන්නවද මේ කෝඩ් එකෙන්?
          .limit(1)
          .get();

      if (querySnapshot.docs.isEmpty) {
        setState(() => _isLoading = false);
        return _showError("Invalid Family Code! No family found.");
      }

      // Step B: කෝඩ් එක හරි නම්, Anonymous Login (Google ඕන නෑ)
      UserCredential userCred = await FirebaseAuth.instance.signInAnonymously();

      if (userCred.user != null) {
        if (mounted) {
          // Member Mode = Join (Pass the verified code)
          Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                  builder: (_) => RoleSelectionScreen(
                      isJoinMode: true, familyCode: inputCode)));
        }
      }
    } catch (e) {
      _showError("Join Error: $e");
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showError(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(msg), backgroundColor: Colors.red));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                // Header UI
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                      color: AppColors.primary.withOpacity(0.1),
                      shape: BoxShape.circle),
                  child: const Icon(Icons.shield_rounded,
                      size: 70, color: AppColors.primary),
                ),
                const SizedBox(height: 20),
                const Text("AuraX Family",
                    style:
                        TextStyle(fontSize: 28, fontWeight: FontWeight.bold)),
                const Text("Connect & Protect",
                    style: TextStyle(color: Colors.grey)),

                const SizedBox(height: 50),

                // 🔴 ADMIN CARD
                _buildCard(
                  title: "Start New Family",
                  subtitle: "For Admins (Secure with Google)",
                  icon: Icons.add_moderator,
                  color: Colors.blue.shade50,
                  iconColor: Colors.blue,
                  onTap: _startNewFamily,
                ),

                const SizedBox(height: 20),
                const Text("OR",
                    style: TextStyle(
                        fontWeight: FontWeight.bold, color: Colors.grey)),
                const SizedBox(height: 20),

                // 🟢 MEMBER CARD (DIRECT CODE INPUT)
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.green.shade50,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Colors.green.withOpacity(0.3)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text("Join with Code",
                          style: TextStyle(
                              fontWeight: FontWeight.bold, fontSize: 16)),
                      const Text("For Members (Direct Login)",
                          style: TextStyle(fontSize: 12, color: Colors.grey)),
                      const SizedBox(height: 15),
                      TextField(
                        controller: _codeController,
                        keyboardType: TextInputType.number,
                        style: const TextStyle(
                            fontWeight: FontWeight.bold, letterSpacing: 2),
                        decoration: InputDecoration(
                          hintText: "Enter Code",
                          filled: true,
                          fillColor: Colors.white,
                          border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide.none),
                          suffixIcon: IconButton(
                            icon: _isLoading
                                ? const SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                        strokeWidth: 2))
                                : const Icon(Icons.arrow_forward_rounded,
                                    color: Colors.green),
                            onPressed: _isLoading ? null : _joinWithCode,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCard(
      {required String title,
      required String subtitle,
      required IconData icon,
      required Color color,
      required Color iconColor,
      required VoidCallback onTap}) {
    return GestureDetector(
      onTap: _isLoading ? null : onTap,
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: iconColor.withOpacity(0.3))),
        child: Row(
          children: [
            CircleAvatar(
                backgroundColor: Colors.white,
                child: Icon(icon, color: iconColor)),
            const SizedBox(width: 15),
            Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                  Text(title,
                      style: const TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 16)),
                  Text(subtitle,
                      style: const TextStyle(fontSize: 11, color: Colors.grey)),
                ])),
            const Icon(Icons.chevron_right, color: Colors.grey),
          ],
        ),
      ),
    );
  }
}
