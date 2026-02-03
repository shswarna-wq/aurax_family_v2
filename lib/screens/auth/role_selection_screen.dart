import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import '../../core/app_colors.dart';
import '../dashboard/main_navigation.dart';

class RoleSelectionScreen extends StatefulWidget {
  final bool isJoinMode;
  final String? familyCode;

  const RoleSelectionScreen(
      {super.key, required this.isJoinMode, this.familyCode});

  @override
  State<RoleSelectionScreen> createState() => _RoleSelectionScreenState();
}

class _RoleSelectionScreenState extends State<RoleSelectionScreen> {
  final _realNameController = TextEditingController();
  final _nicknameController = TextEditingController();
  String? _selectedRole;
  bool _isLoading = false;
  bool _isGoogleLinked = false;

  // ✅ Fix: Dedicated instance for Linking (මෙන්න මේකයි අලුත් වෙනස)
  final GoogleSignIn _googleSignIn = GoogleSignIn(scopes: ['email']);

  final List<Map<String, dynamic>> _roles = [
    {'label': 'Mother', 'val': 'Mother', 'icon': Icons.face_3},
    {'label': 'Father', 'val': 'Father', 'icon': Icons.security},
    {'label': 'Son', 'val': 'Son', 'icon': Icons.directions_run},
    {'label': 'Daughter', 'val': 'Daughter', 'icon': Icons.person_3},
    {'label': 'Grandpa', 'val': 'Grandpa', 'icon': Icons.auto_stories},
    {'label': 'Grandma', 'val': 'Grandma', 'icon': Icons.soup_kitchen},
    {'label': 'Other', 'val': 'Other', 'icon': Icons.star},
  ];

  @override
  void initState() {
    super.initState();
    final user = FirebaseAuth.instance.currentUser;
    if (user != null && !user.isAnonymous) {
      _isGoogleLinked = true;
    }
  }

  // 🔥 OPTIONAL: Link Google for Backup
  Future<void> _linkGoogleAccount() async {
    try {
      setState(() => _isLoading = true);

      // ✅ Fix: Use the instance method (.signIn() on _googleSignIn)
      final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();

      if (googleUser != null) {
        final GoogleSignInAuthentication googleAuth =
            await googleUser.authentication;

        final AuthCredential credential = GoogleAuthProvider.credential(
          accessToken: googleAuth.accessToken,
          idToken: googleAuth.idToken,
        );

        // Link the anonymous account to Google
        await FirebaseAuth.instance.currentUser?.linkWithCredential(credential);

        setState(() {
          _isGoogleLinked = true;
          _isLoading = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text("Backup Enabled! Account Linked."),
            backgroundColor: Colors.green));
      } else {
        // User cancelled the sign-in
        setState(() => _isLoading = false);
      }
    } catch (e) {
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text("Link Error: $e")));
    }
  }

  void _finishSetup() async {
    if (_selectedRole == null ||
        _realNameController.text.isEmpty ||
        _nicknameController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Please fill all details")));
      return;
    }

    setState(() => _isLoading = true);

    try {
      User? user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        String finalCode = widget.familyCode ??
            (100000 + DateTime.now().millisecondsSinceEpoch % 899999)
                .toString();

        await FirebaseFirestore.instance.collection('users').doc(user.uid).set({
          'uid': user.uid,
          'role': widget.isJoinMode ? 'member' : 'admin',
          'familyRole': _selectedRole,
          'fullName': _realNameController.text.trim(),
          'nickname': _nicknameController.text.trim(),
          'familyCode': finalCode,
          'photoUrl': user.photoURL,
          'isAnonymous': user.isAnonymous,
          'batteryLevel': 100,
          'steps': 0,
          'isLocationShared': true,
          'lastActive': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));

        if (mounted) {
          Navigator.pushAndRemoveUntil(
              context,
              MaterialPageRoute(builder: (_) => const MainNavigation()),
              (route) => false);
        }
      }
    } catch (e) {
      print(e);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
          title: const Text("Your Profile"),
          backgroundColor: Colors.white,
          foregroundColor: Colors.black,
          elevation: 0),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 🔥 OPTIONAL BACKUP BANNER (Only for Anonymous Users)
              if (!_isGoogleLinked)
                Container(
                  margin: const EdgeInsets.only(bottom: 20),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                      color: Colors.orange.shade50,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: Colors.orange.shade200)),
                  child: Row(
                    children: [
                      const Icon(Icons.cloud_off, color: Colors.orange),
                      const SizedBox(width: 10),
                      const Expanded(
                          child: Text(
                              "Backup not enabled. Data is safe with Admin.",
                              style: TextStyle(
                                  fontSize: 12, color: Colors.brown))),
                      TextButton(
                          onPressed: _linkGoogleAccount,
                          child: const Text("Link Google"))
                    ],
                  ),
                ),

              const Text("Who are you?",
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 15),

              // Role Grid
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: _roles.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 4,
                    childAspectRatio: 0.8,
                    crossAxisSpacing: 10,
                    mainAxisSpacing: 10),
                itemBuilder: (context, index) {
                  final role = _roles[index];
                  bool isSelected = _selectedRole == role['val'];
                  return GestureDetector(
                    onTap: () => setState(() => _selectedRole = role['val']),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      decoration: BoxDecoration(
                          color: isSelected ? AppColors.primary : Colors.white,
                          borderRadius: BorderRadius.circular(15),
                          border: Border.all(
                              color: isSelected
                                  ? AppColors.primary
                                  : Colors.grey.shade300)),
                      child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(role['icon'],
                                size: 28,
                                color: isSelected ? Colors.white : Colors.grey),
                            const SizedBox(height: 5),
                            Text(role['label'],
                                style: TextStyle(
                                    fontSize: 10,
                                    color: isSelected
                                        ? Colors.white
                                        : Colors.black))
                          ]),
                    ),
                  );
                },
              ),

              const SizedBox(height: 20),
              TextField(
                  controller: _realNameController,
                  decoration: const InputDecoration(
                      labelText: "Full Name", border: OutlineInputBorder())),
              const SizedBox(height: 15),
              TextField(
                  controller: _nicknameController,
                  decoration: const InputDecoration(
                      labelText: "Nickname (Display Name)",
                      border: OutlineInputBorder())),

              const SizedBox(height: 30),
              SizedBox(
                  width: double.infinity,
                  height: 55,
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : _finishSetup,
                    style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(15))),
                    child: _isLoading
                        ? const CircularProgressIndicator(color: Colors.white)
                        : const Text("Finish Setup",
                            style:
                                TextStyle(fontSize: 18, color: Colors.white)),
                  )),
            ],
          ),
        ),
      ),
    );
  }
}
