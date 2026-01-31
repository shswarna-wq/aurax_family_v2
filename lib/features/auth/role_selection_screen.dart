import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:animate_do/animate_do.dart';
import 'package:firebase_auth/firebase_auth.dart'; // Auth
import 'package:cloud_firestore/cloud_firestore.dart'; // Database
import '../dashboard/dashboard_screen.dart';

class RoleSelectionScreen extends StatefulWidget {
  const RoleSelectionScreen({super.key});

  @override
  State<RoleSelectionScreen> createState() => _RoleSelectionScreenState();
}

class _RoleSelectionScreenState extends State<RoleSelectionScreen> {
  bool _isLoading = false;

  // 🔥 අලුත් Input Fields (Code & Name)
  final TextEditingController _codeController = TextEditingController();
  final TextEditingController _nicknameController = TextEditingController();

  // රෝල්ස් ලිස්ට් එක
  final List<Map<String, dynamic>> _roles = [
    {"name": "අම්මා", "icon": Icons.woman},
    {"name": "තාත්තා", "icon": Icons.man},
    {"name": "පුතා", "icon": Icons.boy},
    {"name": "දුව", "icon": Icons.girl},
    {"name": "ආච්චි", "icon": Icons.elderly_woman},
    {"name": "සීයා", "icon": Icons.elderly},
  ];

  String? _selectedRole;

  // 🔥 Code එකෙන් Join වෙන Function එක (Anonymous Login)
  Future<void> _joinFamilyWithCode() async {
    // 1. Validation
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

      // 2. කෝඩ් එක හරිද බලනවා (Admin කෙනෙක් ඉන්නවද?)
      final querySnapshot = await FirebaseFirestore.instance
          .collection('users')
          .where('familyCode', isEqualTo: code)
          .where('role', isEqualTo: 'Admin')
          .limit(1)
          .get();

      if (querySnapshot.docs.isEmpty) {
        throw "මෙම කෝඩ් එක වැරදියි. Admin ගෙන් නිවැරදි කෝඩ් එක ඉල්ලාගන්න.";
      }

      // 3. Firebase එකට Anonymous (නමක් නැතුව) ලොග් වෙනවා
      UserCredential userCredential =
          await FirebaseAuth.instance.signInAnonymously();
      User? user = userCredential.user;

      if (user != null) {
        // 4. ඩේටාබේස් එකට විස්තර දානවා
        await FirebaseFirestore.instance.collection('users').doc(user.uid).set({
          'uid': user.uid,
          'name': _nicknameController.text.trim(),
          'nickname': _nicknameController.text.trim(),
          'email': "No Email",
          'photoUrl': null,
          'role': 'Member', // සාමාජිකයෙක්
          'familyRole': _selectedRole, // අම්මා/තාත්තා
          'familyCode': code, // Admin ගේ කෝඩ් එක
          'isAnonymous': true, // 🔥 Anonymous User
          'joinedAt': FieldValue.serverTimestamp(),
          'lastLogin': FieldValue.serverTimestamp(),
        });

        // 5. Dashboard එකට යවනවා
        if (mounted) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (context) => const DashboardScreen(),
            ),
          );
        }
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Error: ${e.toString()}")),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: const Color(0xFF00695C),
        title: Text(
          "Join Family",
          style: GoogleFonts.poppins(fontSize: 18, color: Colors.white),
        ),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
                child: Icon(Icons.family_restroom,
                    size: 50, color: Color(0xFF00695C))),
            const SizedBox(height: 10),
            Center(
              child: Text(
                "පවුලට එකතු වන්න",
                style: GoogleFonts.poppins(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: const Color(0xFF00695C)),
              ),
            ),
            Center(
              child: Text(
                "Admin ලබා දුන් කෝඩ් එක සහ ඔබේ විස්තර ඇතුළත් කරන්න.",
                style: GoogleFonts.poppins(fontSize: 12, color: Colors.grey),
                textAlign: TextAlign.center,
              ),
            ),
            const SizedBox(height: 30),

            // 1. Code Input
            Text("Family Code",
                style: GoogleFonts.poppins(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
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
            const SizedBox(height: 8),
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

            // 3. Roles Grid
            Text("ඔබ කවුද? (Role)",
                style: GoogleFonts.poppins(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
              ),
              itemCount: _roles.length,
              itemBuilder: (context, index) {
                bool isSelected = _selectedRole == _roles[index]['name'];
                return GestureDetector(
                  onTap: () {
                    setState(() {
                      _selectedRole = _roles[index]['name'];
                    });
                  },
                  child: FadeInUp(
                    delay: Duration(milliseconds: index * 50),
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
                          width: 2,
                        ),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            _roles[index]['icon'],
                            size: 30,
                            color: isSelected
                                ? const Color(0xFF4CAF50)
                                : Colors.grey,
                          ),
                          const SizedBox(height: 5),
                          Text(
                            _roles[index]['name'],
                            style: GoogleFonts.poppins(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: isSelected
                                  ? const Color(0xFF2E7D32)
                                  : Colors.black87,
                            ),
                          ),
                        ],
                      ),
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
                onPressed: _isLoading ? null : _joinFamilyWithCode,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF00695C),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(15),
                  ),
                ),
                child: _isLoading
                    ? const CircularProgressIndicator(color: Colors.white)
                    : Text(
                        "එකතු වන්න (Join)",
                        style: GoogleFonts.poppins(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
