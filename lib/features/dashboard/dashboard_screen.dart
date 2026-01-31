import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:animate_do/animate_do.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'dart:math';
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

  @override
  void initState() {
    super.initState();
    _sensorService.startTracking(); // Sensors ON
  }

  // --- Functions ---
  double _getDistanceInKm(double lat1, double lon1, double lat2, double lon2) {
    var p = 0.017453292519943295;
    var a = 0.5 -
        cos((lat2 - lat1) * p) / 2 +
        cos(lat1 * p) * cos(lat2 * p) * (1 - cos((lon2 - lon1) * p)) / 2;
    return 12742 * asin(sqrt(a));
  }

  String _formatDistance(double km) {
    if (km == 0) return "Here";
    return km < 1 ? "${(km * 1000).toInt()} m" : "${km.toStringAsFixed(1)} km";
  }

  bool _isOnline(Timestamp? lastSeen) {
    if (lastSeen == null) return false;
    return DateTime.now().difference(lastSeen.toDate()).inMinutes < 5;
  }

  String _formatLastSeen(Timestamp? lastSeen) {
    if (lastSeen == null) return "Offline";
    Duration diff = DateTime.now().difference(lastSeen.toDate());
    if (diff.inMinutes < 5) return "Online";
    if (diff.inMinutes < 60) return "${diff.inMinutes}m ago";
    return "${diff.inHours}h ago";
  }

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
        title: Text("Remove Member",
            style: GoogleFonts.poppins(
                color: _alertRed, fontWeight: FontWeight.bold)),
        content: Text("Remove $name from family?"),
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

  // --- LEADERBOARD POPUP ---
  void _showLeaderboard(String familyCode) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) {
        return Container(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              Text("🏆 Step Leaderboard",
                  style: GoogleFonts.poppins(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: _tealDark)),
              const SizedBox(height: 10),
              Expanded(
                child: StreamBuilder<QuerySnapshot>(
                  stream: _firestore
                      .collection('users')
                      .where('familyCode', isEqualTo: familyCode)
                      .orderBy('steps', descending: true)
                      .snapshots(),
                  builder: (context, snapshot) {
                    if (!snapshot.hasData)
                      return const Center(child: CircularProgressIndicator());
                    var docs = snapshot.data!.docs;
                    return ListView.builder(
                      itemCount: docs.length,
                      itemBuilder: (context, index) {
                        var data = docs[index].data() as Map<String, dynamic>;
                        return ListTile(
                          leading: CircleAvatar(
                              backgroundColor:
                                  index == 0 ? Colors.amber : Colors.grey[300],
                              child: Text("${index + 1}")),
                          title: Text(data['nickname'] ?? "Unknown",
                              style: GoogleFonts.poppins(
                                  fontWeight: FontWeight.bold)),
                          trailing: Text("${data['steps'] ?? 0} Steps",
                              style: GoogleFonts.poppins(
                                  color: _tealPrimary,
                                  fontWeight: FontWeight.bold)),
                        );
                      },
                    );
                  },
                ),
              )
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    // 🔥 Get Family Code once for all tabs
    return StreamBuilder<DocumentSnapshot>(
        stream: _firestore.collection('users').doc(user?.uid).snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData)
            return const Scaffold(
                body: Center(child: CircularProgressIndicator()));

          var myData = snapshot.data!.data() as Map<String, dynamic>;
          String familyCode = myData['familyCode'] ?? "";

          Widget currentScreen;
          switch (_selectedIndex) {
            case 0:
              currentScreen = const SafetyTab();
              break; // Safety
            case 1:
              currentScreen =
                  ConnectTab(familyCode: familyCode, myUid: user!.uid);
              break; // 🔥 Connect Fixed
            case 4:
              currentScreen = const Center(child: Text("Meds"));
              break;
            case 2:
            default:
              currentScreen = _buildHomeDashboard(myData, familyCode);
              break; // Home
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
                      icon: Icon(Icons.shield_outlined), label: 'Safety'),
                  BottomNavigationBarItem(
                      icon: Icon(Icons.connect_without_contact),
                      label: 'Connect'),
                  BottomNavigationBarItem(
                      icon: Icon(Icons.home_filled), label: 'Home'),
                  BottomNavigationBarItem(
                      icon: Icon(Icons.feed_outlined), label: 'Feed'),
                  BottomNavigationBarItem(
                      icon: Icon(Icons.medical_services_outlined),
                      label: 'Meds'),
                ],
              ),
            ),
          );
        });
  }

  // --- HOME DASHBOARD ---
  Widget _buildHomeDashboard(Map<String, dynamic> myData, String familyCode) {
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
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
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
                // 🔥 Step Champion Banner (Fixed Blinking)
                StreamBuilder<QuerySnapshot>(
                  stream: _firestore
                      .collection('users')
                      .where('familyCode', isEqualTo: familyCode)
                      .orderBy('steps', descending: true)
                      .limit(1)
                      .snapshots(),
                  builder: (context, snap) {
                    // Default Data
                    String champName = "Start Walking";
                    int champSteps = 0;

                    if (snap.hasData && snap.data!.docs.isNotEmpty) {
                      var d =
                          snap.data!.docs.first.data() as Map<String, dynamic>;
                      champName = d['nickname'] ?? "Unknown";
                      champSteps = d['steps'] ?? 0;
                    }

                    // Removed FadeInDown to stop blinking on update
                    return GestureDetector(
                      onTap: () => _showLeaderboard(familyCode),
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
                          Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text("Step Champion 🏆",
                                    style: GoogleFonts.poppins(
                                        fontSize: 12,
                                        color: Colors.white,
                                        fontWeight: FontWeight.bold)),
                                Text(champName,
                                    style: GoogleFonts.poppins(
                                        fontSize: 18,
                                        color: Colors.white,
                                        fontWeight: FontWeight.bold)),
                              ]),
                          const Spacer(),
                          Text("$champSteps",
                              style: GoogleFonts.poppins(
                                  fontSize: 22,
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold)),
                        ]),
                      ),
                    );
                  },
                ),

                // My Card
                _buildMemberCard(myData, isMe: true),
                const SizedBox(height: 20),
                Text("Family Members",
                    style: GoogleFonts.poppins(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.grey[700])),
                const SizedBox(height: 10),

                // Family List
                StreamBuilder<QuerySnapshot>(
                  stream: _firestore
                      .collection('users')
                      .where('familyCode', isEqualTo: familyCode)
                      .snapshots(),
                  builder: (context, familySnapshot) {
                    if (!familySnapshot.hasData)
                      return const Center(child: CircularProgressIndicator());
                    var members = familySnapshot.data!.docs
                        .where((m) => m['uid'] != user!.uid)
                        .toList();

                    if (members.isEmpty)
                      return const Text("No family members yet.");

                    return ListView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: members.length,
                      itemBuilder: (context, index) {
                        var mData =
                            members[index].data() as Map<String, dynamic>;
                        // Pass my location to calculate distance
                        return _buildMemberCard(mData,
                            isMe: false,
                            myLat: myData['latitude'],
                            myLng: myData['longitude']);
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
  }

  // --- 🔥 MEMBER CARD (ALL FIXES) ---
  Widget _buildMemberCard(Map<String, dynamic> data,
      {required bool isMe, double? myLat, double? myLng}) {
    String name = isMe ? "Me" : (data['nickname'] ?? "Member");
    int battery = data['batteryLevel'] ?? 100;

    // 🔥 Battery Charging Check (Must check 'true')
    bool isCharging = data['isCharging'] == true;

    int steps = data['steps'] ?? 0;
    String status = data['status'] ?? "Active"; // 🔥 Walking/Driving Status
    Timestamp? lastSeen = data['lastLogin'];
    String address = data['address'] ?? "Locating...";
    String uid = data['uid'];

    // 🔥 Distance Calculation Logic
    double distKm = 0.0;
    if (!isMe &&
        myLat != null &&
        myLng != null &&
        data['latitude'] != null &&
        data['longitude'] != null) {
      distKm =
          _getDistanceInKm(myLat, myLng, data['latitude'], data['longitude']);
    }
    String distanceStr = isMe ? "Here" : _formatDistance(distKm);

    bool isOnline = isMe ? true : _isOnline(lastSeen);
    bool isDanger = (data['isSOS'] == true);

    // Battery Icon Logic
    IconData batIcon =
        isCharging ? Icons.battery_charging_full : Icons.battery_std;
    Color batColor = isCharging
        ? Colors.green[700]!
        : (battery < 20 ? Colors.red : Colors.black);

    // Status Icon Logic
    IconData statusIcon = Icons.accessibility;
    if (status.contains("Walking"))
      statusIcon = Icons.directions_walk;
    else if (status.contains("Driving"))
      statusIcon = Icons.directions_car;
    else if (status.contains("Sleeping")) statusIcon = Icons.bed;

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

                    // 🔥 Charging Indicator (Yellow Bolt)
                    if (isCharging)
                      Positioned(
                          right: 0,
                          bottom: 0,
                          child: Container(
                              padding: const EdgeInsets.all(2),
                              decoration: const BoxDecoration(
                                  color: Colors.white, shape: BoxShape.circle),
                              child: const Icon(Icons.bolt,
                                  color: Colors.amber, size: 20))),

                    // Online Dot
                    if (isOnline && !isMe)
                      Positioned(
                          right: 2,
                          top: 2,
                          child: Container(
                              width: 12,
                              height: 12,
                              decoration: BoxDecoration(
                                  color: _safeGreen,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                      color: Colors.white, width: 2)))),
                  ]),
                  const SizedBox(width: 15),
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
                  IconButton(
                      icon: const Icon(Icons.map, color: Colors.blue),
                      onPressed: () {
                        if (data['latitude'] != null) {
                          Navigator.push(
                              context,
                              MaterialPageRoute(
                                  builder: (context) => MapScreen(
                                      initialLat: data['latitude'],
                                      initialLng: data['longitude'])));
                        }
                      }),
                ]),
              ),
              const Divider(height: 1),
              Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _buildStat(batIcon, "$battery%", batColor,
                          isCharging ? "Charging" : "Battery"),
                      _buildStat(Icons.directions_walk, "$steps", _tealPrimary,
                          "Steps"),
                      _buildStat(Icons.near_me, distanceStr, _tealDark, "Dist"),

                      // 🔥 Activity Status
                      _buildStat(statusIcon, status.split(" ")[0],
                          Colors.purple, "Activity"),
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

// --- 🔥 CONNECT TAB (Family List for Chat/Call) ---
class ConnectTab extends StatelessWidget {
  final String familyCode;
  final String myUid;
  const ConnectTab({super.key, required this.familyCode, required this.myUid});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
          title: const Text("Family Connect"),
          backgroundColor: const Color(0xFF004D40),
          foregroundColor: Colors.white),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('users')
            .where('familyCode', isEqualTo: familyCode)
            .snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData)
            return const Center(child: CircularProgressIndicator());
          var members = snapshot.data!.docs
              .where((m) => m['uid'] != myUid)
              .toList(); // Filter me out

          if (members.isEmpty)
            return const Center(child: Text("No family members found."));

          return ListView.builder(
            padding: const EdgeInsets.all(10),
            itemCount: members.length,
            itemBuilder: (context, index) {
              var m = members[index].data() as Map<String, dynamic>;
              return Card(
                elevation: 3,
                margin: const EdgeInsets.only(bottom: 10),
                child: ListTile(
                  leading: CircleAvatar(
                      backgroundImage: m['photoUrl'] != null
                          ? NetworkImage(m['photoUrl'])
                          : null,
                      child: m['photoUrl'] == null
                          ? Text(m['nickname'][0])
                          : null),
                  title: Text(m['nickname'],
                      style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: const Text("Tap to chat"),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                          icon: const Icon(Icons.call, color: Colors.green),
                          onPressed: () {}),
                      IconButton(
                          icon: const Icon(Icons.videocam, color: Colors.blue),
                          onPressed: () {}),
                    ],
                  ),
                  onTap: () {
                    // Navigate to Chat Screen (Logic to be added later)
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                        content:
                            Text("Chat with ${m['nickname']} coming soon!")));
                  },
                ),
              );
            },
          );
        },
      ),
    );
  }
}

// --- 🔥 SAFETY TAB WIDGET (SOS + Weather) ---
class SafetyTab extends StatelessWidget {
  const SafetyTab({super.key});

  @override
  Widget build(BuildContext context) {
    final User? user = FirebaseAuth.instance.currentUser;
    final int today = DateTime.now().day;
    final int hour = DateTime.now().hour;
    final bool isNight = hour > 18 || hour < 6;

    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .doc(user?.uid)
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData)
          return const Center(child: CircularProgressIndicator());
        var userData = snapshot.data!.data() as Map<String, dynamic>;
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

                // Weather Card
                FadeInDown(
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                        gradient: LinearGradient(
                            colors: isNight
                                ? [
                                    const Color(0xFF1A237E),
                                    const Color(0xFF3949AB)
                                  ]
                                : [
                                    const Color(0xFF29B6F6),
                                    const Color(0xFF039BE5)
                                  ]),
                        borderRadius: BorderRadius.circular(20)),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(DateFormat('hh:mm a').format(DateTime.now()),
                                  style: GoogleFonts.poppins(
                                      fontSize: 32,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.white)),
                              Text(
                                  DateFormat('EEE, d MMM')
                                      .format(DateTime.now()),
                                  style: GoogleFonts.poppins(
                                      fontSize: 16, color: Colors.white70)),
                            ]),
                        Column(children: [
                          Icon(isNight ? Icons.nights_stay : Icons.wb_sunny,
                              color: Colors.amber, size: 40),
                          const SizedBox(height: 5),
                          Text(isNight ? "24°C Clear" : "30°C Sunny",
                              style: GoogleFonts.poppins(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold)),
                        ])
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 30),

                // SOS Button (Parents Only)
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
                    Text(DateFormat('MMMM yyyy').format(DateTime.now()),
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
