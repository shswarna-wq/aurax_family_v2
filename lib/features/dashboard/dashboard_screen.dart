import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:animate_do/animate_do.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:math';
import 'package:intl/intl.dart';
import '../auth/login_screen.dart';
import '../../services/sensor_service.dart';
import '../map/map_screen.dart';

// --- MAIN DASHBOARD SCREEN ---
class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  int _selectedIndex = 2; // Home මැද
  final User? user = FirebaseAuth.instance.currentUser;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final SensorService _sensorService = SensorService();

  // Colors
  final Color _tealDark = const Color(0xFF004D40);
  final Color _tealPrimary = const Color(0xFF00695C);
  final Color _tealLight = const Color(0xFF80CBC4);
  final Color _bgLight = const Color(0xFFF0F4F4);
  final Color _alertRed = const Color(0xFFD32F2F);
  final Color _safeGreen = const Color(0xFF2E7D32);
  final Color _alertOrange = const Color(0xFFF57C00);

  @override
  void initState() {
    super.initState();
    _sensorService.startTracking(); // Sensors ON
  }

  // Time Formatter
  String _formatLastSeen(Timestamp? lastSeen) {
    if (lastSeen == null) return "Offline";
    Duration diff = DateTime.now().difference(lastSeen.toDate());
    if (diff.inMinutes < 1) return "Online";
    if (diff.inMinutes < 60) return "${diff.inMinutes}m ago";
    return "${diff.inHours}h ago";
  }

  String _getLocalTime() {
    return DateFormat('hh:mm a').format(DateTime.now());
  }

  double _getDistanceInKm(
      double? lat1, double? lon1, double? lat2, double? lon2) {
    if (lat1 == null || lon1 == null || lat2 == null || lon2 == null)
      return 0.0;
    var p = 0.017453292519943295;
    var a = 0.5 -
        cos((lat2 - lat1) * p) / 2 +
        cos(lat1 * p) * cos(lat2 * p) * (1 - cos((lon2 - lon1) * p)) / 2;
    return 12742 * asin(sqrt(a));
  }

  String _formatDistance(double km) =>
      km < 1 ? "${(km * 1000).toInt()} m" : "${km.toStringAsFixed(1)} km";

  Future<void> _signOut() async {
    await FirebaseAuth.instance.signOut();
    await GoogleSignIn().signOut();
    if (mounted)
      Navigator.pushReplacement(context,
          MaterialPageRoute(builder: (context) => const LoginScreen()));
  }

  void _removeMember(String targetUid, String name) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title:
            Text("Remove Member", style: GoogleFonts.poppins(color: _alertRed)),
        content: Text("Remove $name?"),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("Cancel")),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: _alertRed),
            onPressed: () {
              _firestore
                  .collection('users')
                  .doc(targetUid)
                  .update({'familyCode': null, 'role': 'None'});
              Navigator.pop(context);
            },
            child: const Text("Remove", style: TextStyle(color: Colors.white)),
          )
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    Widget currentScreen;
    switch (_selectedIndex) {
      case 0:
        currentScreen = const SafetyTab();
        break; // 🔥 Safety Tab (Defined Below)
      case 1:
        currentScreen = const Center(child: Text("Connect"));
        break;
      case 4:
        currentScreen = const Center(child: Text("Meds"));
        break;
      case 2:
      default:
        currentScreen = _buildHomeDashboard();
        break; // 🔥 Home
    }

    return Scaffold(
      backgroundColor: _bgLight,
      body: currentScreen,
      bottomNavigationBar: Theme(
        data: Theme.of(context).copyWith(canvasColor: _tealDark),
        child: BottomNavigationBar(
          currentIndex: _selectedIndex,
          onTap: (index) {
            if (index == 5)
              _signOut();
            else
              setState(() => _selectedIndex = index);
          },
          type: BottomNavigationBarType.fixed,
          backgroundColor: _tealDark,
          selectedItemColor: _tealLight,
          unselectedItemColor: Colors.white38,
          items: const [
            BottomNavigationBarItem(
                icon: Icon(Icons.shield_outlined), label: 'Safety'), // 0
            BottomNavigationBarItem(
                icon: Icon(Icons.connect_without_contact),
                label: 'Connect'), // 1
            BottomNavigationBarItem(
                icon: Icon(Icons.home_filled), label: 'Home'), // 2
            BottomNavigationBarItem(
                icon: Icon(Icons.feed_outlined), label: 'Feed'), // 3
            BottomNavigationBarItem(
                icon: Icon(Icons.medical_services_outlined),
                label: 'Meds'), // 4
          ],
        ),
      ),
    );
  }

  // 🔥 HOME DASHBOARD CONTENT
  Widget _buildHomeDashboard() {
    return StreamBuilder<DocumentSnapshot>(
      stream: _firestore.collection('users').doc(user?.uid).snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData)
          return Center(child: CircularProgressIndicator(color: _tealPrimary));

        var myData = snapshot.data!.data() as Map<String, dynamic>?;
        String familyCode = myData?['familyCode'] ?? "No Code";

        return Column(
          children: [
            // Header
            Container(
              decoration: BoxDecoration(
                  gradient: LinearGradient(colors: [_tealDark, _tealPrimary]),
                  borderRadius:
                      const BorderRadius.vertical(bottom: Radius.circular(30))),
              padding: const EdgeInsets.fromLTRB(25, 60, 25, 25),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text("AuraX Protect",
                            style: GoogleFonts.poppins(
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                                color: Colors.white)),
                        Text("Code: $familyCode",
                            style: GoogleFonts.poppins(
                                fontSize: 13, color: Colors.white70)),
                      ]),
                  IconButton(
                      icon: const Icon(Icons.logout, color: Colors.white),
                      onPressed: _signOut),
                ],
              ),
            ),

            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    // Step Champion Banner
                    FadeInDown(
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 20),
                        padding: const EdgeInsets.all(15),
                        decoration: BoxDecoration(
                            gradient: const LinearGradient(
                                colors: [Color(0xFFFFD700), Color(0xFFFFA000)]),
                            borderRadius: BorderRadius.circular(20),
                            boxShadow: [
                              BoxShadow(
                                  color: Colors.orange.withOpacity(0.3),
                                  blurRadius: 10)
                            ]),
                        child: Row(children: [
                          const Icon(Icons.emoji_events,
                              color: Colors.white, size: 32),
                          const SizedBox(width: 15),
                          Text("Step Champion",
                              style: GoogleFonts.poppins(
                                  fontSize: 18,
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold)),
                        ]),
                      ),
                    ),

                    // Cards List
                    if (myData != null)
                      _buildMasterMemberCard(myData, isMe: true),

                    const SizedBox(height: 10),
                    Text("Family Members",
                        style: GoogleFonts.poppins(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.grey[700])),
                    const SizedBox(height: 10),

                    StreamBuilder<QuerySnapshot>(
                      stream: _firestore
                          .collection('users')
                          .where('familyCode', isEqualTo: familyCode)
                          .snapshots(),
                      builder: (context, familySnapshot) {
                        if (!familySnapshot.hasData)
                          return const Center(
                              child: CircularProgressIndicator());
                        var members = familySnapshot.data!.docs
                            .where((m) => m['uid'] != user!.uid)
                            .toList();
                        return ListView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: members.length,
                          itemBuilder: (context, index) {
                            var mData =
                                members[index].data() as Map<String, dynamic>;
                            return _buildMasterMemberCard(mData, isMe: false);
                          },
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  // --- 🔥 CARD WIDGET (With Steps, Charging, Address & Map Button) ---
  Widget _buildMasterMemberCard(Map<String, dynamic> data,
      {required bool isMe}) {
    String name = isMe ? "Me" : (data['nickname'] ?? "Member");
    int battery = data['batteryLevel'] ?? 100;
    bool isCharging = data['isCharging'] ?? false;
    int steps = data['steps'] ?? 0;
    String status = data['status'] ?? "Active";
    Timestamp? lastSeen = data['lastLogin'];
    String address = data['address'] ?? "Locating...";
    String uid = data['uid'];

    double distKm = isMe
        ? 0.0
        : _getDistanceInKm(data['latitude'], data['longitude'], 0, 0);
    String distanceStr = isMe ? "Here" : _formatDistance(distKm);

    bool isDanger = (data['isSOS'] ?? false);

    return GestureDetector(
      onLongPress: (!isMe) ? () => _removeMember(uid, name) : null,
      child: FadeInUp(
        child: Container(
          margin: const EdgeInsets.only(bottom: 15),
          decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: isDanger ? Border.all(color: _alertRed, width: 2) : null,
              boxShadow: [
                BoxShadow(
                    color: Colors.grey.withOpacity(0.1),
                    blurRadius: 15,
                    offset: const Offset(0, 5))
              ]),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(15),
                child: Row(children: [
                  // Avatar + Charging Icon
                  Stack(children: [
                    CircleAvatar(
                        radius: 30,
                        backgroundColor: _bgLight,
                        backgroundImage: data['photoUrl'] != null
                            ? NetworkImage(data['photoUrl'])
                            : null,
                        child: data['photoUrl'] == null
                            ? Text(name[0],
                                style: TextStyle(
                                    color: _tealPrimary,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 24))
                            : null),
                    if (isCharging)
                      Positioned(
                          right: 0,
                          bottom: 0,
                          child: Icon(Icons.bolt,
                              color: Colors.amber[800], size: 22)),
                  ]),
                  const SizedBox(width: 15),
                  // Name + Address
                  Expanded(
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                        Text(name,
                            style: GoogleFonts.poppins(
                                fontWeight: FontWeight.bold, fontSize: 18)),
                        Text(address,
                            style: GoogleFonts.poppins(
                                fontSize: 12, color: Colors.grey[700]),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis),
                      ])),
                  // Map Button
                  IconButton(
                      icon: const Icon(Icons.map, color: Colors.blue),
                      onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (context) => const MapScreen()))),
                ]),
              ),
              const Divider(height: 1),
              // Stats
              Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _buildStat(Icons.battery_std, "$battery%", Colors.black,
                          "Battery"),
                      _buildStat(Icons.directions_walk, "$steps", _tealPrimary,
                          "Steps"),
                      _buildStat(Icons.history, _formatLastSeen(lastSeen),
                          Colors.grey, "Seen"),
                      _buildStat(Icons.local_activity, status, Colors.purple,
                          "Status"),
                    ]),
              ),
              if (isDanger)
                Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(8),
                    color: _alertRed,
                    child: Text("SOS ALERT",
                        textAlign: TextAlign.center,
                        style: GoogleFonts.poppins(
                            color: Colors.white, fontWeight: FontWeight.bold)))
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStat(IconData icon, String value, Color color, String label) {
    return Column(children: [
      Icon(icon, size: 20, color: color),
      Text(value,
          style: GoogleFonts.poppins(
              fontSize: 12, fontWeight: FontWeight.bold, color: color)),
      Text(label, style: GoogleFonts.poppins(fontSize: 10, color: Colors.grey))
    ]);
  }
}

// --- 🔥 SAFETY TAB WIDGET (IN SAME FILE TO FIX ERROR) ---
class SafetyTab extends StatelessWidget {
  const SafetyTab({super.key});

  @override
  Widget build(BuildContext context) {
    final User? user = FirebaseAuth.instance.currentUser;
    final String currentMonth = DateFormat('MMMM yyyy').format(DateTime.now());
    final int today = DateTime.now().day;

    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .doc(user?.uid)
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData)
          return const Center(child: CircularProgressIndicator());
        var userData = snapshot.data!.data() as Map<String, dynamic>;
        // SOS Check: Parent Only
        bool isParent = userData['role'] == 'Member';

        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              children: [
                Text("Safety Center",
                    style: GoogleFonts.poppins(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: const Color(0xFF004D40))),
                const SizedBox(height: 20),
                // Time Card
                FadeInDown(
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                        gradient: const LinearGradient(
                            colors: [Color(0xFF00695C), Color(0xFF004D40)]),
                        borderRadius: BorderRadius.circular(20)),
                    child: Column(children: [
                      Text(DateFormat('hh:mm a').format(DateTime.now()),
                          style: GoogleFonts.poppins(
                              fontSize: 40,
                              fontWeight: FontWeight.bold,
                              color: Colors.white)),
                      Text(DateFormat('EEEE, d MMMM').format(DateTime.now()),
                          style: GoogleFonts.poppins(
                              fontSize: 16, color: Colors.white70)),
                    ]),
                  ),
                ),
                const SizedBox(height: 30),
                // SOS Button
                if (isParent) ...[
                  Center(
                      child: AvatarGlow(
                          child: Material(
                              elevation: 10.0,
                              shape: const CircleBorder(),
                              child: CircleAvatar(
                                  backgroundColor: const Color(0xFFD32F2F),
                                  radius: 60.0,
                                  child: InkWell(
                                      borderRadius: BorderRadius.circular(100),
                                      onTap: () {
                                        ScaffoldMessenger.of(context)
                                            .showSnackBar(const SnackBar(
                                                content:
                                                    Text("🚨 SOS ALERT SENT!"),
                                                backgroundColor: Colors.red));
                                        FirebaseFirestore.instance
                                            .collection('users')
                                            .doc(user!.uid)
                                            .update({'isSOS': true});
                                      },
                                      child: const Icon(Icons.touch_app,
                                          size: 50, color: Colors.white)))))),
                  const SizedBox(height: 10),
                  Text("TAP FOR SOS",
                      style: GoogleFonts.poppins(
                          color: Colors.red, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 30),
                ],
                // Calendar
                Text("Calendar",
                    style: GoogleFonts.poppins(
                        fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(15),
                  decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20)),
                  child: Column(children: [
                    Text(currentMonth,
                        style:
                            GoogleFonts.poppins(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 10),
                    GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: 7,
                                mainAxisSpacing: 5,
                                crossAxisSpacing: 5),
                        itemCount: 30,
                        itemBuilder: (context, index) {
                          int day = index + 1;
                          bool isToday = day == today;
                          return Container(
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                  color: isToday
                                      ? const Color(0xFF00695C)
                                      : Colors.transparent,
                                  shape: BoxShape.circle),
                              child: Text("$day",
                                  style: TextStyle(
                                      color: isToday
                                          ? Colors.white
                                          : Colors.black)));
                        }),
                  ]),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

// Avatar Glow Class
class AvatarGlow extends StatefulWidget {
  final Widget child;
  const AvatarGlow({required this.child, super.key});
  @override
  State<AvatarGlow> createState() => _AvatarGlowState();
}

class _AvatarGlowState extends State<AvatarGlow>
    with SingleTickerProviderStateMixin {
  late AnimationController _c;
  @override
  void initState() {
    _c = AnimationController(vsync: this, duration: const Duration(seconds: 1))
      ..repeat(reverse: true);
    super.initState();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ScaleTransition(
      scale: Tween(begin: 0.95, end: 1.05).animate(_c), child: widget.child);
}
