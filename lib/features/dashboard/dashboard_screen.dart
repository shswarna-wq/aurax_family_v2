import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:animate_do/animate_do.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:math';
import 'package:intl/intl.dart';
import '../auth/login_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  int _selectedIndex = 2;
  final User? user = FirebaseAuth.instance.currentUser;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // --- 🎨 Professional Teal Gradient Theme ---
  final Color _tealDark = const Color(0xFF004D40);
  final Color _tealPrimary = const Color(0xFF00695C);
  final Color _tealLight = const Color(0xFF80CBC4);
  final Color _bgLight = const Color(0xFFF0F4F4);

  // Alerts
  final Color _alertRed = const Color(0xFFD32F2F);
  final Color _alertOrange = const Color(0xFFF57C00);
  final Color _safeGreen = const Color(0xFF2E7D32);

  // --- Functions ---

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

  String _formatDistance(double km) {
    if (km < 1) return "${(km * 1000).toInt()} m";
    return "${km.toStringAsFixed(1)} km";
  }

  bool _isSafeZone(double km) {
    return km <= 0.5;
  }

  String _formatLastSeen(Timestamp? lastSeen) {
    if (lastSeen == null) return "Offline";
    Duration diff = DateTime.now().difference(lastSeen.toDate());
    if (diff.inMinutes < 1) return "Now";
    if (diff.inMinutes < 60) return "${diff.inMinutes}m ago";
    if (diff.inHours < 24) return "${diff.inHours}h ago";
    return "${diff.inDays}d ago";
  }

  String _getLocalTime(Timestamp? timestamp) {
    if (timestamp == null) return DateFormat('hh:mm a').format(DateTime.now());
    return DateFormat('hh:mm a').format(timestamp.toDate());
  }

  Future<void> _signOut() async {
    await FirebaseAuth.instance.signOut();
    await GoogleSignIn().signOut();
    if (mounted)
      Navigator.pushReplacement(context,
          MaterialPageRoute(builder: (context) => const LoginScreen()));
  }

  // 🔥 REMOVE MEMBER FUNCTION (Available for Everyone)
  void _removeMember(String targetUid, String name) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text("Remove Member",
            style: GoogleFonts.poppins(
                fontWeight: FontWeight.bold, color: _alertRed)),
        content: Text("ඔබට විශ්වාසද '$name' ව පවුලෙන් ඉවත් කරන්න?",
            style: GoogleFonts.poppins()),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("Cancel")),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: _alertRed),
            onPressed: () async {
              // ඩේටාබේස් එකෙන් එයාගේ Family Code එක මකනවා (එතකොට එයා අයින් වෙනවා)
              await _firestore
                  .collection('users')
                  .doc(targetUid)
                  .update({'familyCode': null, 'role': 'None'});
              if (context.mounted) {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                    content: Text("Member Removed Successfully")));
              }
            },
            child: const Text("Remove", style: TextStyle(color: Colors.white)),
          )
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bgLight,
      body: StreamBuilder<DocumentSnapshot>(
        stream: _firestore.collection('users').doc(user?.uid).snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData)
            return Center(
                child: CircularProgressIndicator(color: _tealPrimary));

          var myData = snapshot.data!.data() as Map<String, dynamic>?;
          String familyCode = myData?['familyCode'] ?? "No Code";
          String myRole = myData?['role'] ?? "Member";
          double? myLat = myData?['latitude'];
          double? myLon = myData?['longitude'];

          return Column(
            children: [
              // --- 1. Attractive Gradient Header ---
              Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [_tealDark, _tealPrimary],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: const BorderRadius.only(
                      bottomLeft: Radius.circular(35),
                      bottomRight: Radius.circular(35)),
                  boxShadow: [
                    BoxShadow(
                        color: _tealPrimary.withOpacity(0.4),
                        blurRadius: 15,
                        offset: const Offset(0, 8))
                  ],
                ),
                padding: const EdgeInsets.fromLTRB(25, 60, 25, 25),
                child: Column(
                  children: [
                    Row(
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
                            const SizedBox(height: 5),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                  color: Colors.white.withOpacity(0.15),
                                  borderRadius: BorderRadius.circular(10)),
                              child: Row(
                                children: [
                                  Icon(Icons.vpn_key,
                                      size: 14, color: _tealLight),
                                  const SizedBox(width: 5),
                                  Text("Code: $familyCode",
                                      style: GoogleFonts.poppins(
                                          fontSize: 13,
                                          color: Colors.white,
                                          letterSpacing: 1)),
                                ],
                              ),
                            ),
                          ],
                        ),
                        Container(
                          padding: const EdgeInsets.all(2),
                          decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border:
                                  Border.all(color: Colors.white, width: 2)),
                          child: CircleAvatar(
                            radius: 24,
                            backgroundColor: Colors.white,
                            backgroundImage: user?.photoURL != null
                                ? NetworkImage(user!.photoURL!)
                                : null,
                            child: user?.photoURL == null
                                ? Icon(Icons.person, color: _tealPrimary)
                                : null,
                          ),
                        )
                      ],
                    ),
                  ],
                ),
              ),

              // --- 2. Body ---
              Expanded(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // 🔥 SOS BUTTON (Only for Members - Parents)
                      if (myRole == 'Member')
                        FadeInDown(
                          child: Container(
                            width: double.infinity,
                            height: 70,
                            margin: const EdgeInsets.only(bottom: 20),
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                  colors: [_alertRed, const Color(0xFFFF5252)]),
                              borderRadius: BorderRadius.circular(20),
                              boxShadow: [
                                BoxShadow(
                                    color: _alertRed.withOpacity(0.4),
                                    blurRadius: 12,
                                    offset: const Offset(0, 6))
                              ],
                            ),
                            child: Material(
                              color: Colors.transparent,
                              child: InkWell(
                                borderRadius: BorderRadius.circular(20),
                                onTap: () {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                          content: Text(
                                              "SOS Activated! Notifying Family..."),
                                          backgroundColor: Colors.red));
                                },
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    const Icon(Icons.emergency_share,
                                        color: Colors.white, size: 32),
                                    const SizedBox(width: 15),
                                    Text("EMERGENCY SOS",
                                        style: GoogleFonts.poppins(
                                            fontSize: 18,
                                            fontWeight: FontWeight.bold,
                                            color: Colors.white,
                                            letterSpacing: 1)),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),

                      Text("My Status",
                          style: GoogleFonts.poppins(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Colors.grey[700])),
                      const SizedBox(height: 10),

                      // 🔥 MY CARD
                      if (myData != null)
                        _buildMasterMemberCard(myData, myLat, myLon,
                            isMe: true),

                      const SizedBox(height: 20),
                      Text("Family Members",
                          style: GoogleFonts.poppins(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Colors.grey[700])),
                      const SizedBox(height: 10),

                      // 🔥 Family List Stream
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

                          if (members.isEmpty) {
                            return Center(
                              child: Padding(
                                padding: const EdgeInsets.all(30.0),
                                child: Column(
                                  children: [
                                    Icon(Icons.family_restroom,
                                        size: 50, color: Colors.grey[300]),
                                    const SizedBox(height: 10),
                                    Text("No members yet.",
                                        style: GoogleFonts.poppins(
                                            color: Colors.grey)),
                                  ],
                                ),
                              ),
                            );
                          }

                          return ListView.builder(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: members.length,
                            itemBuilder: (context, index) {
                              var mData =
                                  members[index].data() as Map<String, dynamic>;
                              return _buildMasterMemberCard(mData, myLat, myLon,
                                  isMe: false);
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
      ),

      // --- 3. Bottom Nav Bar ---
      bottomNavigationBar: Theme(
        data: Theme.of(context).copyWith(canvasColor: _tealDark),
        child: Container(
          decoration: BoxDecoration(
            boxShadow: [
              BoxShadow(
                  color: Colors.black12,
                  blurRadius: 10,
                  offset: const Offset(0, -5))
            ],
          ),
          child: BottomNavigationBar(
            currentIndex: _selectedIndex,
            onTap: (index) {
              if (index == 4)
                _signOut();
              else
                setState(() => _selectedIndex = index);
            },
            type: BottomNavigationBarType.fixed,
            backgroundColor: _tealDark,
            selectedItemColor: _tealLight,
            unselectedItemColor: Colors.white38,
            showUnselectedLabels: true,
            selectedLabelStyle:
                GoogleFonts.poppins(fontSize: 11, fontWeight: FontWeight.w600),
            unselectedLabelStyle: GoogleFonts.poppins(fontSize: 10),
            elevation: 0,
            items: const [
              BottomNavigationBarItem(
                  icon: Icon(Icons.security_outlined), label: 'Safety'),
              BottomNavigationBarItem(
                  icon: Icon(Icons.chat_bubble_outline), label: 'Chat'),
              BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Home'),
              BottomNavigationBarItem(
                  icon: Icon(Icons.feed_outlined), label: 'Feed'),
              BottomNavigationBarItem(
                  icon: Icon(Icons.medical_services_outlined), label: 'Meds'),
            ],
          ),
        ),
      ),
    );
  }

  // --- ✨ The Masterpiece Card ---
  Widget _buildMasterMemberCard(
      Map<String, dynamic> data, double? myLat, double? myLon,
      {required bool isMe}) {
    String name = isMe ? "Me" : (data['nickname'] ?? "Member");
    String role = data['familyRole'] ?? "Member";
    int battery = data['batteryLevel'] ?? 100;
    bool isCharging = data['isCharging'] ?? false;
    bool isSOS = data['isSOS'] ?? false;
    bool isFall = data['isFallDetected'] ?? false;
    int steps = data['steps'] ?? 0;
    Timestamp? lastSeen = data['lastLogin'];
    String status = data['status'] ?? "Active";
    String uid = data['uid'];

    double distKm = isMe
        ? 0.0
        : _getDistanceInKm(myLat, myLon, data['latitude'], data['longitude']);
    bool isSafe = isMe ? true : _isSafeZone(distKm);
    String distanceStr = isMe ? "Here" : _formatDistance(distKm);

    bool isDanger = isSOS || isFall;
    Color statusColor =
        isDanger ? _alertRed : (isSafe ? _safeGreen : _alertOrange);

    return GestureDetector(
      // 🔥 Long Press to Remove (Enabled for EVERYONE except self)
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
            ],
          ),
          child: Column(
            children: [
              // --- Header ---
              Padding(
                padding: const EdgeInsets.all(15),
                child: Row(
                  children: [
                    Stack(
                      children: [
                        CircleAvatar(
                          radius: 26,
                          backgroundColor: _bgLight,
                          backgroundImage: data['photoUrl'] != null
                              ? NetworkImage(data['photoUrl'])
                              : null,
                          child: data['photoUrl'] == null
                              ? Text(name[0],
                                  style: TextStyle(
                                      color: _tealPrimary,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 20))
                              : null,
                        ),
                        if (isCharging)
                          Positioned(
                              right: 0,
                              bottom: 0,
                              child: Icon(Icons.bolt,
                                  color: Colors.amber[700], size: 18)),
                      ],
                    ),
                    const SizedBox(width: 15),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(name,
                              style: GoogleFonts.poppins(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                  color: Colors.black87)),
                          Row(
                            children: [
                              Icon(Icons.circle, size: 8, color: statusColor),
                              const SizedBox(width: 5),
                              Text(
                                  isDanger
                                      ? "DANGER"
                                      : (isSafe ? "Safe Zone" : "Out of Zone"),
                                  style: GoogleFonts.poppins(
                                      fontSize: 12,
                                      color: statusColor,
                                      fontWeight: FontWeight.w600)),
                            ],
                          )
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(distanceStr,
                            style: GoogleFonts.poppins(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                color: _tealDark)),
                        Text(isMe ? "Location" : "Distance",
                            style: GoogleFonts.poppins(
                                fontSize: 10, color: Colors.grey)),
                      ],
                    )
                  ],
                ),
              ),

              const Divider(
                  height: 1, color: Colors.black12, indent: 15, endIndent: 15),

              // --- Stats Grid ---
              Padding(
                padding:
                    const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _buildStat(
                        isCharging ? Icons.bolt : Icons.battery_std,
                        "$battery%",
                        battery < 20 ? _alertRed : Colors.black87,
                        "Battery"),
                    _buildStat(
                        Icons.access_time,
                        isMe
                            ? _getLocalTime(Timestamp.now())
                            : _formatLastSeen(lastSeen),
                        Colors.black87,
                        isMe ? "Time" : "Last Seen"),
                    _buildStat(
                        Icons.directions_walk, "$steps", _tealPrimary, "Steps"),
                    _buildStat(
                        status == "Sleeping"
                            ? Icons.bed
                            : (status == "Out" ? Icons.run_circle : Icons.home),
                        status,
                        Colors.black87,
                        "Status"),
                  ],
                ),
              ),

              // --- Danger Banner ---
              if (isDanger)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                      color: _alertRed,
                      borderRadius: const BorderRadius.only(
                          bottomLeft: Radius.circular(18),
                          bottomRight: Radius.circular(18))),
                  child: Text(isFall ? "FALL DETECTED!" : "SOS ALERT!",
                      textAlign: TextAlign.center,
                      style: GoogleFonts.poppins(
                          color: Colors.white, fontWeight: FontWeight.bold)),
                )
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStat(IconData icon, String value, Color color, String label) {
    return Column(
      children: [
        Icon(icon, size: 20, color: color),
        const SizedBox(height: 4),
        Text(value,
            style: GoogleFonts.poppins(
                fontSize: 13, fontWeight: FontWeight.bold, color: color)),
        Text(label,
            style: GoogleFonts.poppins(fontSize: 10, color: Colors.grey)),
      ],
    );
  }
}
