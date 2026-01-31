import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../dashboard/dashboard_screen.dart';

class MemberJoinScreen extends StatefulWidget {
  const MemberJoinScreen({super.key});

  @override
  State<MemberJoinScreen> createState() => _MemberJoinScreenState();
}

class _MemberJoinScreenState extends State<MemberJoinScreen> {
  bool _isLoading = false;
  final TextEditingController _codeController = TextEditingController();
  final TextEditingController _nicknameController = TextEditingController();

  // Roles
  final List<Map<String, dynamic>> _roles = [
    {"name": "අම්මා", "icon": Icons.woman},
    {"name": "තාත්තා", "icon": Icons.man},
    {"name": "පුතා", "icon": Icons.boy},
    {"name": "දුව", "icon": Icons.girl},
    {"name": "ආච්චි", "icon": Icons.elderly_woman},
    {"name": "සීයා", "icon": Icons.elderly},
  ];
  String? _selectedRole;

  // 🔥 Google නැතුව කෙලින්ම Code එකෙන් Join වෙන Function එක
  Future<void> _joinFamilyAnonymously() async {
    if (_codeController.text.length < 5) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text("කරුණාකර නිවැරදි කෝඩ් එක ඇතුළත් කරන්න.")));
      return;
    }
    if (_nicknameController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("කරුණාකර ඔබේ නම ඇතුළත් කරන්න.")));
      return;
    }
    if (_selectedRole == null) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("කරුණාකර ඔබේ භූමිකාව (Role) තෝරන්න.")));
      return;
    }

    setState(() => _isLoading = true);

    try {
      String code = _codeController.text.trim();

      // 1. මේ කෝඩ් එක තියෙන Admin කෙනෙක් ඉන්නවද බලනවා
      final querySnapshot = await FirebaseFirestore.instance
          .collection('users')
          .where('familyCode', isEqualTo: code)
          .where('role', isEqualTo: 'Admin')
          .limit(1)
          .get();

      if (querySnapshot.docs.isEmpty) {
        throw "මෙම කෝඩ් එක වැරදියි. Admin ගෙන් නිවැරදි කෝඩ් එක ඉල්ලාගන්න.";
      }

      // 2. Firebase එකට Anonymous (නමක් නැතුව) ලොග් වෙනවා
      UserCredential userCredential =
          await FirebaseAuth.instance.signInAnonymously();
      User? user = userCredential.user;

      if (user != null) {
        // 3. ඩේටාබේස් එකට විස්තර දානවා
        await FirebaseFirestore.instance.collection('users').doc(user.uid).set({
          'uid': user.uid,
          'name': _nicknameController.text.trim(),
          'nickname': _nicknameController.text.trim(),
          'email': "No Email", // ඊමේල් නෑ
          'photoUrl': null, // ෆොටෝ නෑ
          'role': 'Member',
          'familyRole': _selectedRole,
          'familyCode': code,
          'isAnonymous': true, // 🔥 Anonymous User කෙනෙක් බව සටහන් කරගන්නවා
          'joinedAt': FieldValue.serverTimestamp(),
          'lastLogin': FieldValue.serverTimestamp(),
        });

        if (mounted) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (context) => const DashboardScreen()),
          );
        }
      }
    } catch (e) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.toString())));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: Text("Join Family",
            style: GoogleFonts.poppins(color: Colors.white)),
        backgroundColor: const Color(0xFF00695C),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
                child: Icon(Icons.family_restroom,
                    size: 60, color: Color(0xFF00695C))),
            const SizedBox(height: 10),
            Center(
                child: Text("පවුලට එකතු වන්න",
                    style: GoogleFonts.poppins(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: const Color(0xFF00695C)))),
            Center(
                child: Text("Admin ලබා දුන් කෝඩ් එක ඇතුළත් කරන්න.",
                    style:
                        GoogleFonts.poppins(fontSize: 12, color: Colors.grey))),

            const SizedBox(height: 30),

            // 1. Code Input
            Text("Family Code",
                style: GoogleFonts.poppins(fontWeight: FontWeight.bold)),
            const SizedBox(height: 10),
            TextField(
              controller: _codeController,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                hintText: "Ex: 123456",
                border:
                    OutlineInputBorder(borderRadius: BorderRadius.circular(15)),
                prefixIcon: const Icon(Icons.vpn_key, color: Color(0xFF00695C)),
              ),
            ),

            const SizedBox(height: 20),

            // 2. Name Input
            Text("ඔබේ නම (Nickname)",
                style: GoogleFonts.poppins(fontWeight: FontWeight.bold)),
            const SizedBox(height: 10),
            TextField(
              controller: _nicknameController,
              decoration: InputDecoration(
                hintText: "උදා: තාත්තා / අම්මා",
                border:
                    OutlineInputBorder(borderRadius: BorderRadius.circular(15)),
                prefixIcon: const Icon(Icons.person, color: Color(0xFF00695C)),
              ),
            ),

            const SizedBox(height: 20),

            // 3. Role Selection
            Text("ඔබ කවුද? (Role)",
                style: GoogleFonts.poppins(fontWeight: FontWeight.bold)),
            const SizedBox(height: 10),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3, mainAxisSpacing: 10, crossAxisSpacing: 10),
              itemCount: _roles.length,
              itemBuilder: (context, index) {
                bool isSelected = _selectedRole == _roles[index]['name'];
                return GestureDetector(
                  onTap: () =>
                      setState(() => _selectedRole = _roles[index]['name']),
                  child: Container(
                    decoration: BoxDecoration(
                      color: isSelected
                          ? const Color(0xFFE8F5E9)
                          : Colors.grey[100],
                      borderRadius: BorderRadius.circular(15),
                      border: Border.all(
                          color: isSelected
                              ? const Color(0xFF4CAF50)
                              : Colors.transparent,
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
                                fontSize: 12, fontWeight: FontWeight.bold)),
                      ],
                    ),
                  ),
                );
              },
            ),

            const SizedBox(height: 30),

            // 4. Join Button
            SizedBox(
              width: double.infinity,
              height: 55,
              child: ElevatedButton(
                onPressed: _isLoading ? null : _joinFamilyAnonymously,
                style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF00695C),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(15))),
                child: _isLoading
                    ? const CircularProgressIndicator(color: Colors.white)
                    : Text("එකතු වන්න",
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
