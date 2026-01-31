import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:math'; // Random Code හදන්න
import '../dashboard/dashboard_screen.dart';

class ProfileSetupScreen extends StatefulWidget {
  final User user; // Google වලින් ආපු යූසර්

  const ProfileSetupScreen({super.key, required this.user});

  @override
  State<ProfileSetupScreen> createState() => _ProfileSetupScreenState();
}

class _ProfileSetupScreenState extends State<ProfileSetupScreen> {
  final TextEditingController _nicknameController = TextEditingController();
  String? _selectedRole;
  bool _isSaving = false;

  final List<Map<String, dynamic>> _roles = [
    {"name": "අම්මා", "icon": Icons.woman},
    {"name": "තාත්තා", "icon": Icons.man},
    {"name": "සීයා", "icon": Icons.elderly},
    {"name": "ආච්චි", "icon": Icons.elderly_woman},
    {"name": "පුතා", "icon": Icons.boy},
    {"name": "දුව", "icon": Icons.girl},
  ];

  @override
  void initState() {
    super.initState();
    // Google නම ඔටෝම Nickname එකට දානවා
    _nicknameController.text = widget.user.displayName ?? "";
  }

  // 🔥 Random 6-Digit Family Code එකක් හදනවා
  String _generateFamilyCode() {
    var rng = Random();
    return (rng.nextInt(900000) + 100000).toString();
  }

  Future<void> _saveAndContinue() async {
    if (_selectedRole == null || _nicknameController.text.isEmpty) return;

    setState(() => _isSaving = true);

    try {
      String familyCode = _generateFamilyCode();

      // Firestore එකට සේව් කරනවා (PhD Level Logic)
      await FirebaseFirestore.instance
          .collection('users')
          .doc(widget.user.uid)
          .set({
        'uid': widget.user.uid,
        'name': widget.user.displayName, // Google Name
        'nickname': _nicknameController.text.trim(), // 🔥 අලුත් Nickname එක
        'email': widget.user.email,
        'photoUrl': widget.user.photoURL,
        'role': 'Admin', // පවුල හදන කෙනා
        'familyRole': _selectedRole, // අම්මා/තාත්තා
        'familyCode': familyCode, // 🔥 පවුලේ කෝඩ් එක
        'createdAt': FieldValue.serverTimestamp(),
        'lastLogin': FieldValue.serverTimestamp(),
      });

      if (mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const DashboardScreen()),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text("Error: $e")));
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: const Color(0xFF00695C),
        title: Text("Profile Setup",
            style: GoogleFonts.poppins(color: Colors.white)),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 10),
            Center(
                child: Text("ඔබ කවුද?",
                    style: GoogleFonts.poppins(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: const Color(0xFF00695C)))),
            const SizedBox(height: 20),
            Text("ඔබේ නම (Nickname)",
                style:
                    GoogleFonts.poppins(fontSize: 14, color: Colors.grey[700])),
            const SizedBox(height: 10),
            TextField(
              controller: _nicknameController,
              decoration: InputDecoration(
                border:
                    OutlineInputBorder(borderRadius: BorderRadius.circular(15)),
                prefixIcon: const Icon(Icons.person, color: Color(0xFF00695C)),
                hintText: "Enter your nickname",
              ),
            ),
            const SizedBox(height: 30),
            Text("පවුලේ ඔබේ භූමිකාව",
                style:
                    GoogleFonts.poppins(fontSize: 14, color: Colors.grey[700])),
            const SizedBox(height: 10),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3, crossAxisSpacing: 10, mainAxisSpacing: 10),
              itemCount: _roles.length,
              itemBuilder: (context, index) {
                bool isSelected = _selectedRole == _roles[index]['name'];
                return GestureDetector(
                  onTap: () =>
                      setState(() => _selectedRole = _roles[index]['name']),
                  child: Container(
                    decoration: BoxDecoration(
                      color:
                          isSelected ? const Color(0xFFE8F5E9) : Colors.white,
                      borderRadius: BorderRadius.circular(15),
                      border: Border.all(
                          color: isSelected
                              ? const Color(0xFF4CAF50)
                              : Colors.grey[300]!,
                          width: 2),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(_roles[index]['icon'],
                            color: isSelected
                                ? const Color(0xFF4CAF50)
                                : Colors.grey),
                        const SizedBox(height: 5),
                        Text(_roles[index]['name'],
                            style: GoogleFonts.poppins(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: isSelected
                                    ? const Color(0xFF2E7D32)
                                    : Colors.black87)),
                      ],
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 40),
            SizedBox(
              width: double.infinity,
              height: 55,
              child: ElevatedButton(
                onPressed: (_selectedRole == null || _isSaving)
                    ? null
                    : _saveAndContinue,
                style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF00695C),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(15))),
                child: _isSaving
                    ? const CircularProgressIndicator(color: Colors.white)
                    : Text("Save & Start",
                        style: GoogleFonts.poppins(
                            fontSize: 18,
                            color: Colors.white,
                            fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
