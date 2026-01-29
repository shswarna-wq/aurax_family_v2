import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:animate_do/animate_do.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  int _selectedIndex = 2; // Home

  // --- Theme Colors (පරණ ඇප් එකේ පාටවල්) ---
  final Color _primaryGreen = const Color(0xFF00C853); // Viberant Green
  final Color _darkBackground = const Color(0xFF0F172A);
  final Color _cardColor = const Color(0xFF1E293B);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _darkBackground,

      // 1. App Bar
      appBar: AppBar(
        backgroundColor: _cardColor,
        elevation: 0,
        leading: Icon(Icons.security, color: _primaryGreen),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              "Parent Care X", // පරණ නම මතක් වෙන්න
              style: GoogleFonts.poppins(
                fontWeight: FontWeight.bold,
                fontSize: 18,
                color: Colors.white,
              ),
            ),
            Text(
              "Admin Mode",
              style: GoogleFonts.poppins(fontSize: 10, color: Colors.grey),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.notifications_outlined, color: Colors.white),
            onPressed: () {},
          ),
          IconButton(
            icon: const Icon(Icons.settings_outlined, color: Colors.white),
            onPressed: () {},
          ),
        ],
      ),

      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // --- 2. Top Banner (Green Gradient - පරණ විදියටම) ---
            FadeInDown(
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [
                      Color(0xFF00B09B),
                      Color(0xFF96C93D),
                    ], // Green Gradient
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(15),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.greenAccent.withOpacity(0.3),
                      blurRadius: 15,
                      offset: const Offset(0, 5),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.2),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.emoji_events,
                        color: Colors.white,
                        size: 30,
                      ),
                    ),
                    const SizedBox(width: 15),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "Top Walker",
                          style: GoogleFonts.poppins(
                            color: Colors.white70,
                            fontSize: 12,
                          ),
                        ),
                        Text(
                          "Putha (You)",
                          style: GoogleFonts.poppins(
                            // Font එක Poppins කළා
                            color: Colors.white,
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          "1,240 Steps today",
                          style: GoogleFonts.poppins(
                            color: Colors.white,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),

            // --- 3. Family Grid ---
            GridView.count(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: 2,
              crossAxisSpacing: 15,
              mainAxisSpacing: 15,
              childAspectRatio: 0.75,
              children: [
                _buildMemberCard(
                  name: "Putha (Me)",
                  status: "Online • Relaxing",
                  battery: "100%",
                  isMe: true,
                  color: _primaryGreen,
                ),
                _buildMemberCard(
                  name: "Thaththa",
                  status: "Malé, Maldives",
                  battery: "85%",
                  isMe: false,
                  color: Colors.white, // අනිත් අයගේ බෝඩර් එක සුදු පාටින්
                  lastSeen: "08:21 AM",
                ),
                _buildMemberCard(
                  name: "Amma",
                  status: "Home • Safe",
                  battery: "42%",
                  isMe: false,
                  color: Colors.white,
                  lastSeen: "Just now",
                ),
                _buildAddMemberCard(),
              ],
            ),
          ],
        ),
      ),

      // --- 4. Bottom Nav (Green Active Color) ---
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: Colors.white10, width: 0.5)),
        ),
        child: BottomNavigationBar(
          backgroundColor: _cardColor,
          selectedItemColor: _primaryGreen, // Active එක කොළ පාට
          unselectedItemColor: Colors.grey,
          type: BottomNavigationBarType.fixed,
          currentIndex: _selectedIndex,
          onTap: (index) {
            setState(() {
              _selectedIndex = index;
            });
          },
          selectedLabelStyle: GoogleFonts.poppins(
            fontSize: 12,
            fontWeight: FontWeight.bold,
          ),
          unselectedLabelStyle: GoogleFonts.poppins(fontSize: 10),
          items: const [
            BottomNavigationBarItem(
              icon: Icon(Icons.security),
              label: 'Safety',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.chat_bubble_outline),
              label: 'Chat',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.home_rounded),
              label: 'Home',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.dynamic_feed),
              label: 'Feed',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.medical_services_outlined),
              label: 'Meds',
            ),
          ],
        ),
      ),
    );
  }

  // --- Helper Widgets ---

  Widget _buildMemberCard({
    required String name,
    required String status,
    required String battery,
    required bool isMe,
    required Color color,
    String? lastSeen,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: _cardColor,
        borderRadius: BorderRadius.circular(15), // Rounded Corners
        boxShadow: [
          BoxShadow(
            color: Colors.black12,
            blurRadius: 5,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Avatar Ring
          Container(
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: color, width: 2),
            ),
            child: CircleAvatar(
              radius: 35,
              backgroundColor: Colors.grey[800],
              backgroundImage: isMe
                  ? const AssetImage('assets/me.jpg')
                  : null, // පස්සේ ෆොටෝ දාමු
              child: !isMe
                  ? Text(
                      name[0],
                      style: GoogleFonts.poppins(
                        fontSize: 24,
                        color: Colors.white,
                      ),
                    )
                  : null,
            ),
          ),
          const SizedBox(height: 10),

          // Name
          Text(
            name,
            style: GoogleFonts.poppins(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 16,
            ),
          ),

          // Status
          Text(
            status,
            textAlign: TextAlign.center,
            style: GoogleFonts.poppins(
              color: isMe ? _primaryGreen : Colors.grey[400],
              fontSize: 11,
            ),
          ),

          if (lastSeen != null)
            Text(
              lastSeen,
              style: GoogleFonts.poppins(color: Colors.grey[600], fontSize: 10),
            ),

          const Spacer(),

          // Buttons / Battery
          if (isMe)
            Container(
              margin: const EdgeInsets.only(bottom: 15),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.battery_full, color: Colors.green, size: 16),
                  const SizedBox(width: 5),
                  Text(
                    battery,
                    style: GoogleFonts.poppins(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(width: 10),
                  const Icon(
                    Icons.directions_walk,
                    color: Colors.orange,
                    size: 16,
                  ),
                  const SizedBox(width: 5),
                  Text(
                    "0",
                    style: GoogleFonts.poppins(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            )
          else
            Padding(
              padding: const EdgeInsets.only(bottom: 15),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _buildCircleBtn(Icons.call, Colors.green),
                  const SizedBox(width: 10),
                  _buildCircleBtn(
                    Icons.videocam,
                    Colors.green,
                  ), // කොළ පාට වීඩියෝ බට්න්
                  const SizedBox(width: 10),
                  _buildCircleBtn(Icons.message, Colors.green),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildCircleBtn(IconData icon, Color color) {
    return Container(
      width: 35,
      height: 35,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      child: Icon(icon, color: Colors.white, size: 18),
    );
  }

  Widget _buildAddMemberCard() {
    return Container(
      decoration: BoxDecoration(
        color: _cardColor,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: Colors.white10),
      ),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.add_circle_outline, color: _primaryGreen, size: 40),
            const SizedBox(height: 10),
            Text("Add Member", style: GoogleFonts.poppins(color: Colors.grey)),
          ],
        ),
      ),
    );
  }
}
