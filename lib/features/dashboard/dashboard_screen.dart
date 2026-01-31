import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:animate_do/animate_do.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../auth/login_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  int _selectedIndex = 2;
  final User? user = FirebaseAuth.instance.currentUser;

  // --- Theme Colors ---
  final Color _primaryGreen = const Color(0xFF00695C);
  final Color _accentGreen = const Color(0xFF4CAF50);
  final Color _bgLight = const Color(0xFFF5F7F8);

  Future<void> _signOut() async {
    try {
      await FirebaseAuth.instance.signOut();
      await GoogleSignIn().signOut();
      if (mounted)
        Navigator.pushReplacement(context,
            MaterialPageRoute(builder: (context) => const LoginScreen()));
    } catch (e) {
      debugPrint("Logout Error: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bgLight,
      // 🔥 Real-time Data Stream
      body: StreamBuilder<DocumentSnapshot>(
        stream: FirebaseFirestore.instance
            .collection('users')
            .doc(user?.uid)
            .snapshots(),
        builder: (context, snapshot) {
          // ඩේටා ලෝඩ් වෙනකන් ලස්සන Loading එකක්
          if (!snapshot.hasData) {
            return Center(
                child: CircularProgressIndicator(color: _primaryGreen));
          }

          // ඩේටා ටික ගලවා ගැනීම
          var userData = snapshot.data!.data() as Map<String, dynamic>?;

          // පරිස්සමට ඩේටා හැන්ඩ්ල් කිරීම (Null Safety)
          String nickname =
              userData?['nickname'] ?? user?.displayName ?? "User";
          String familyCode = userData?['familyCode'] ?? "Generating...";
          String role = userData?['familyRole'] ?? "Member";
          String status = "Online"; // මේක පස්සේ Realtime කරමු

          return Column(
            children: [
              // 1. App Bar (Fixed Overflow Issue)
              Container(
                color: _primaryGreen,
                padding: const EdgeInsets.only(
                    top: 50, bottom: 15, left: 20, right: 10),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // 🔥 Expanded දැම්මා - නම දිග වැඩි වුණොත් UI එක කැඩෙන්නේ නෑ
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "AuraX Family",
                            style: GoogleFonts.poppins(
                                fontWeight: FontWeight.bold,
                                fontSize: 22,
                                color: Colors.white),
                          ),
                          const SizedBox(height: 5),
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 2),
                                decoration: BoxDecoration(
                                  color: Colors.white.withOpacity(0.2),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  "Code: $familyCode",
                                  style: GoogleFonts.poppins(
                                      fontSize: 12,
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Flexible(
                                child: Text(
                                  "| $nickname",
                                  style: GoogleFonts.poppins(
                                      fontSize: 13, color: Colors.white70),
                                  overflow: TextOverflow
                                      .ellipsis, // නම දිග වැඩි නම් ... වැටේ
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    // Action Buttons
                    Row(
                      children: [
                        IconButton(
                            icon: const Icon(Icons.notifications_none,
                                color: Colors.white),
                            onPressed: () {}),
                        IconButton(
                            icon: const Icon(Icons.exit_to_app,
                                color: Colors.white),
                            onPressed: _signOut),
                      ],
                    )
                  ],
                ),
              ),

              Expanded(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  child: Column(
                    children: [
                      // 2. Status Card (Top Walker)
                      FadeInDown(
                        duration: const Duration(milliseconds: 500),
                        child: Container(
                          width: double.infinity,
                          margin: const EdgeInsets.all(16),
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                                colors: [Color(0xFF009688), Color(0xFF4CAF50)]),
                            borderRadius: BorderRadius.circular(20),
                            boxShadow: [
                              BoxShadow(
                                  color: _primaryGreen.withOpacity(0.3),
                                  blurRadius: 15,
                                  offset: const Offset(0, 10)),
                            ],
                          ),
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                    color: Colors.white.withOpacity(0.2),
                                    shape: BoxShape.circle),
                                child: const Icon(Icons.emoji_events,
                                    color: Colors.yellowAccent, size: 40),
                              ),
                              const SizedBox(width: 15),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text("Top Walker Today",
                                        style: GoogleFonts.poppins(
                                            color: Colors.white70,
                                            fontSize: 12)),
                                    Text(nickname,
                                        style: GoogleFonts.poppins(
                                            color: Colors.white,
                                            fontSize: 20,
                                            fontWeight: FontWeight.bold),
                                        overflow: TextOverflow.ellipsis),
                                    Text("1,240 steps",
                                        style: GoogleFonts.poppins(
                                            color: Colors.white,
                                            fontSize: 14,
                                            fontWeight: FontWeight.w500)),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),

                      // 3. Family Members Title
                      Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 20, vertical: 10),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text("Family Members",
                                style: GoogleFonts.poppins(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: _primaryGreen)),
                            Text("See All",
                                style: GoogleFonts.poppins(
                                    fontSize: 12, color: Colors.grey)),
                          ],
                        ),
                      ),

                      // 4. Member Grid
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: GridView.count(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          crossAxisCount: 2,
                          crossAxisSpacing: 15,
                          mainAxisSpacing: 15,
                          childAspectRatio: 0.8,
                          children: [
                            // කාඩ් 1: මගේ කාඩ් එක (Real Data)
                            _buildMemberCard(
                              name: nickname,
                              role: role,
                              status: status,
                              battery: "88%",
                              isMe: true,
                              photoUrl: user?.photoURL,
                            ),

                            // කාඩ් 2: තාත්තා (Demo Card - පසුව Database එකෙන් ගමු)
                            _buildMemberCard(
                              name: "Thaththa",
                              role: "Dad",
                              status: "At Work",
                              battery: "65%",
                              isMe: false,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 30),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          boxShadow: [
            BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 20)
          ],
        ),
        child: BottomNavigationBar(
          backgroundColor: Colors.white,
          selectedItemColor: _primaryGreen,
          unselectedItemColor: Colors.grey,
          type: BottomNavigationBarType.fixed,
          currentIndex: _selectedIndex,
          onTap: (index) => setState(() => _selectedIndex = index),
          items: const [
            BottomNavigationBarItem(
                icon: Icon(Icons.security), label: 'Safety'),
            BottomNavigationBarItem(
                icon: Icon(Icons.chat_bubble_outline), label: 'Chat'),
            BottomNavigationBarItem(
                icon: Icon(Icons.home_filled), label: 'Home'),
            BottomNavigationBarItem(icon: Icon(Icons.newspaper), label: 'Feed'),
            BottomNavigationBarItem(
                icon: Icon(Icons.medical_services_outlined), label: 'Meds'),
          ],
        ),
      ),
    );
  }

  // --- Member Card UI ---
  Widget _buildMemberCard({
    required String name,
    required String role,
    required String status,
    required String battery,
    required bool isMe,
    String? photoUrl,
  }) {
    return FadeInUp(
      duration: const Duration(milliseconds: 600),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(25),
          boxShadow: [
            BoxShadow(
                color: Colors.black.withOpacity(0.03),
                blurRadius: 15,
                offset: const Offset(0, 5)),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Profile Image
            Stack(
              alignment: Alignment.bottomRight,
              children: [
                Container(
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                          color: _accentGreen.withOpacity(0.5), width: 2)),
                  child: CircleAvatar(
                    radius: 30,
                    backgroundColor: Colors.grey[100],
                    backgroundImage:
                        photoUrl != null ? NetworkImage(photoUrl) : null,
                    child: photoUrl == null
                        ? Text(name.isNotEmpty ? name[0].toUpperCase() : "?",
                            style: GoogleFonts.poppins(
                                fontSize: 22,
                                fontWeight: FontWeight.bold,
                                color: _primaryGreen))
                        : null,
                  ),
                ),
                // Online Indicator
                Container(
                  width: 14,
                  height: 14,
                  decoration: BoxDecoration(
                      color: Colors.green,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 2)),
                ),
              ],
            ),
            const SizedBox(height: 10),

            // Name & Role
            Text(name,
                style: GoogleFonts.poppins(
                    fontWeight: FontWeight.bold, fontSize: 15),
                overflow: TextOverflow.ellipsis),
            Text(role,
                style: GoogleFonts.poppins(fontSize: 11, color: Colors.grey)),

            const SizedBox(height: 8),

            // Status Tag
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                  color: _primaryGreen.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10)),
              child: Text(status,
                  style: GoogleFonts.poppins(
                      fontSize: 10,
                      color: _primaryGreen,
                      fontWeight: FontWeight.w600)),
            ),

            const SizedBox(height: 10),

            // Battery & Location Icons
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.battery_std, size: 14, color: Colors.green[700]),
                Text(battery,
                    style: GoogleFonts.poppins(
                        fontSize: 10, color: Colors.grey[700])),
                const SizedBox(width: 8),
                if (!isMe) ...[
                  Icon(Icons.location_on, size: 14, color: Colors.red[400]),
                  Text("Map",
                      style: GoogleFonts.poppins(
                          fontSize: 10, color: Colors.grey[700])),
                ]
              ],
            )
          ],
        ),
      ),
    );
  }
}
