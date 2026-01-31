import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:animate_do/animate_do.dart';
import 'package:firebase_auth/firebase_auth.dart'; // User ගන්න
import 'package:cloud_firestore/cloud_firestore.dart'; // Data Save කරන්න
import '../dashboard/dashboard_screen.dart';

class RoleSelectionScreen extends StatefulWidget {
  const RoleSelectionScreen({super.key});

  @override
  State<RoleSelectionScreen> createState() => _RoleSelectionScreenState();
}

class _RoleSelectionScreenState extends State<RoleSelectionScreen> {
  bool _isSaving = false; // Save වෙනකොට Loading පෙන්නන්න

  // රෝල්ස් ලිස්ට් එක
  final List<Map<String, dynamic>> _roles = [
    {"name": "අම්මා", "icon": Icons.woman},
    {"name": "තාත්තා", "icon": Icons.man},
    {"name": "සීයා", "icon": Icons.elderly},
    {"name": "ආච්චි", "icon": Icons.elderly_woman},
    {"name": "පුතා", "icon": Icons.boy},
    {"name": "දුව", "icon": Icons.girl},
  ];

  String? _selectedRole;

  // 🔥 Database එකට Save කරන Function එක
  Future<void> _saveRoleAndContinue() async {
    setState(() => _isSaving = true);

    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user != null && _selectedRole != null) {
        // 1. Database එක Update කරනවා
        await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .update({
          'role': 'Member', // සාමාජිකයෙක් බව තහවුරු කිරීම
          'familyRole': _selectedRole, // තෝරාගත් නෑකම (අම්මා/තාත්තා)
          'updatedAt': FieldValue.serverTimestamp(),
        });

        // 2. Dashboard එකට යවනවා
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
      // දෝෂයක් ආවොත් කියනවා
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Error saving role: $e")),
        );
      }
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
        title: Text(
          "ඔබේ භූමිකාව තෝරන්න",
          style: GoogleFonts.poppins(fontSize: 18, color: Colors.white),
        ),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Column(
        children: [
          const SizedBox(height: 30),
          Text(
            "පවුලට සම්බන්ධ වීමට ඔබේ රෝල් එක තෝරන්න",
            style: GoogleFonts.poppins(fontSize: 14, color: Colors.grey[600]),
          ),
          const SizedBox(height: 20),

          // Roles Grid
          Expanded(
            child: GridView.builder(
              padding: const EdgeInsets.all(20),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 15,
                mainAxisSpacing: 15,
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
                    delay: Duration(milliseconds: index * 100),
                    child: Container(
                      decoration: BoxDecoration(
                        color:
                            isSelected ? const Color(0xFFE8F5E9) : Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: isSelected
                              ? const Color(0xFF4CAF50)
                              : Colors.grey[300]!,
                          width: 2,
                        ),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            _roles[index]['icon'],
                            size: 50,
                            color: isSelected
                                ? const Color(0xFF4CAF50)
                                : Colors.grey,
                          ),
                          const SizedBox(height: 10),
                          Text(
                            _roles[index]['name'],
                            style: GoogleFonts.poppins(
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
          ),

          // පියවර අවසන් කිරීමේ බට්න් එක
          Padding(
            padding: const EdgeInsets.all(20.0),
            child: SizedBox(
              width: double.infinity,
              height: 55,
              child: ElevatedButton(
                // බට්න් එක ඔබද්දී Save Function එක කෝල් කරනවා
                onPressed: (_selectedRole == null || _isSaving)
                    ? null
                    : _saveRoleAndContinue,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF4CAF50),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(15),
                  ),
                ),
                child: _isSaving
                    ? const CircularProgressIndicator(color: Colors.white)
                    : Text(
                        "ඉදිරියට යන්න",
                        style: GoogleFonts.poppins(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
