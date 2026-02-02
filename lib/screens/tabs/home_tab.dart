import 'dart:async';
import 'dart:math';
import 'dart:ui' as ui;
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geolocator/geolocator.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:battery_plus/battery_plus.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:pedometer/pedometer.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:sensors_plus/sensors_plus.dart';
import '../../core/app_colors.dart';
import '../auth/login_screen.dart'; // For Sign Out

// 🔥 SAFE STRING EXTRACTOR
String _safeString(dynamic value, String fallback) {
  if (value == null) return fallback;
  return value.toString();
}

// ===============================================================
// 📍 MEMBER MAP SCREEN (උඹේ පරණ කෝඩ් එක ඒ විදියටම - Logic Safe)
// ===============================================================
class MemberMapScreen extends StatefulWidget {
  final Map<String, dynamic> userData;
  const MemberMapScreen({super.key, required this.userData});

  @override
  State<MemberMapScreen> createState() => _MemberMapScreenState();
}

class _MemberMapScreenState extends State<MemberMapScreen> {
  BitmapDescriptor? _customIcon;

  @override
  void initState() {
    super.initState();
    _loadCustomMarker();
  }

  Future<void> _loadCustomMarker() async {
    String? photoUrl = widget.userData['photoUrl'];
    String name = _safeString(widget.userData['nickname'], "User");
    int battery = (widget.userData['batteryLevel'] is int)
        ? widget.userData['batteryLevel']
        : 100;
    final Uint8List markerIcon =
        await _getMarkerWithImage(photoUrl, name, battery);
    if (mounted)
      setState(() => _customIcon = BitmapDescriptor.fromBytes(markerIcon));
  }

  Future<Uint8List> _getMarkerWithImage(
      String? url, String name, int battery) async {
    final ui.PictureRecorder pictureRecorder = ui.PictureRecorder();
    final Canvas canvas = Canvas(pictureRecorder);
    const Size size = Size(150, 150);
    final double radius = size.width / 2;
    final Paint borderPaint = Paint()
      ..color = battery < 20
          ? Colors.red
          : (battery > 50 ? Colors.green : Colors.orange)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 10;
    canvas.drawCircle(Offset(radius, radius), radius, borderPaint);
    final Paint circlePaint = Paint()..color = Colors.white;
    canvas.drawCircle(Offset(radius, radius), radius - 10, circlePaint);

    ui.Image? profileImage;
    if (url != null && url.isNotEmpty) {
      try {
        final ByteData data = await NetworkAssetBundle(Uri.parse(url)).load("");
        final Uint8List bytes = data.buffer.asUint8List();
        final ui.Codec codec = await ui.instantiateImageCodec(bytes,
            targetHeight: 120, targetWidth: 120);
        final ui.FrameInfo fi = await codec.getNextFrame();
        profileImage = fi.image;
      } catch (e) {
        print("Img Error: $e");
      }
    }

    if (profileImage != null) {
      Path clipPath = Path()
        ..addOval(Rect.fromCircle(
            center: Offset(radius, radius), radius: radius - 10));
      canvas.clipPath(clipPath);
      canvas.drawImage(profileImage, Offset(radius - 60, radius - 60), Paint());
    } else {
      TextPainter painter = TextPainter(textDirection: ui.TextDirection.ltr);
      painter.text = TextSpan(
        text: name.isNotEmpty ? name[0].toUpperCase() : "?",
        style: const TextStyle(
            fontSize: 60,
            color: AppColors.primary,
            fontWeight: FontWeight.bold),
      );
      painter.layout();
      painter.paint(
          canvas,
          Offset((size.width - painter.width) / 2,
              (size.height - painter.height) / 2));
    }
    final ui.Image img = await pictureRecorder
        .endRecording()
        .toImage(size.width.toInt(), size.height.toInt());
    final ByteData? data = await img.toByteData(format: ui.ImageByteFormat.png);
    return data!.buffer.asUint8List();
  }

  Future<void> _makeCall() async {
    final Uri launchUri = Uri(scheme: 'tel', path: '119');
    if (await canLaunchUrl(launchUri)) await launchUrl(launchUri);
  }

  @override
  Widget build(BuildContext context) {
    bool isShared = widget.userData['isLocationShared'] ?? true;
    bool isEmergency = widget.userData['isEmergency'] ?? false;
    double lat = (widget.userData['latitude'] is num)
        ? (widget.userData['latitude'] as num).toDouble()
        : 0.0;
    double lng = (widget.userData['longitude'] is num)
        ? (widget.userData['longitude'] as num).toDouble()
        : 0.0;
    LatLng currentPos = isShared ? LatLng(lat, lng) : const LatLng(0, 0);

    Set<Polyline> polylines = {};
    if (isShared && widget.userData['locationTrail'] != null) {
      List<dynamic> trailData = widget.userData['locationTrail'];
      List<LatLng> trailPoints = trailData
          .map((p) => LatLng((p['lat'] is num ? p['lat'] : 0.0),
              (p['lng'] is num ? p['lng'] : 0.0)))
          .toList();
      polylines.add(Polyline(
        polylineId: const PolylineId('path'),
        color: isEmergency ? Colors.red : AppColors.primary.withOpacity(0.8),
        width: 6,
        points: trailPoints,
        jointType: JointType.round,
        startCap: Cap.roundCap,
        endCap: Cap.roundCap,
      ));
    }
    String nickname = _safeString(widget.userData['nickname'], "Unknown");
    String batteryStr = _safeString(widget.userData['batteryLevel'], "0");

    return Scaffold(
      appBar: AppBar(
          title: Text(isEmergency ? "🚨 ALERT!" : nickname),
          backgroundColor: isEmergency ? Colors.red : AppColors.primary),
      body: Stack(children: [
        !isShared
            ? const Center(
                child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                    Icon(Icons.location_off, size: 80, color: Colors.grey),
                    SizedBox(height: 20),
                    Text("Location Paused",
                        style: TextStyle(fontSize: 18, color: Colors.grey))
                  ]))
            : GoogleMap(
                initialCameraPosition:
                    CameraPosition(target: currentPos, zoom: 16),
                markers: {
                  Marker(
                      markerId: MarkerId(widget.userData['uid'] ?? 'user'),
                      position: currentPos,
                      icon: _customIcon ?? BitmapDescriptor.defaultMarker,
                      infoWindow: InfoWindow(
                          title: nickname, snippet: "Battery: $batteryStr%"))
                },
                polylines: polylines),
        Positioned(
            bottom: 30,
            left: 20,
            child: FloatingActionButton.extended(
                onPressed: _makeCall,
                backgroundColor: isEmergency ? Colors.redAccent : Colors.green,
                icon: Icon(
                    isEmergency ? Icons.warning_amber_rounded : Icons.call),
                label: Text(isEmergency ? "CALL NOW!" : "Call")))
      ]),
    );
  }
}

// ===============================================================
// 🏠 HOME TAB SCREEN (උඹේ පරණ ලොජික් + අලුත් PhD ඩිසයින් එක)
// ===============================================================
class HomeTabScreen extends StatefulWidget {
  const HomeTabScreen({super.key});
  @override
  State<HomeTabScreen> createState() => _HomeTabScreenState();
}

class _HomeTabScreenState extends State<HomeTabScreen> {
  final Battery _battery = Battery();
  StreamSubscription<Position>? _positionStream;
  StreamSubscription<StepCount>? _stepCountStream;
  StreamSubscription<UserAccelerometerEvent>? _accelerometerStream;
  int _todaySteps = 0;
  String _pedestrianStatus = 'stationary';
  bool _isLocationShared = true;
  bool _isEmergency = false;

  @override
  void initState() {
    super.initState();
    _initMasterSystem();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    try {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(FirebaseAuth.instance.currentUser?.uid)
          .get();
      if (doc.exists && mounted)
        setState(
            () => _isLocationShared = doc.data()?['isLocationShared'] ?? true);
    } catch (e) {
      print("Settings Load Error: $e");
    }
  }

  @override
  void dispose() {
    _positionStream?.cancel();
    _stepCountStream?.cancel();
    _accelerometerStream?.cancel();
    super.dispose();
  }

  // 🔥 CORE SYSTEM (SENSORS & LOGIC) - NOT CHANGED
  Future<void> _initMasterSystem() async {
    await [Permission.location, Permission.activityRecognition].request();
    Pedometer.stepCountStream.listen((event) async {
      int steps = await _calculateDailySteps(event.steps);
      if (mounted) setState(() => _todaySteps = steps);
      _syncServer(stepsOverride: steps);
    });
    Pedometer.pedestrianStatusStream.listen((event) {
      if (mounted) setState(() => _pedestrianStatus = event.status);
      _syncServer();
    });
    _positionStream = Geolocator.getPositionStream(
            locationSettings: const LocationSettings(
                accuracy: LocationAccuracy.bestForNavigation,
                distanceFilter: 5))
        .listen((pos) => _syncServer(pos: pos));
    _accelerometerStream =
        userAccelerometerEvents.listen((UserAccelerometerEvent event) {
      double gForce =
          sqrt(event.x * event.x + event.y * event.y + event.z * event.z);
      if (gForce > 30.0 && !_isEmergency) _triggerEmergencyProtocol();
    });
  }

  void _triggerEmergencyProtocol() async {
    setState(() => _isEmergency = true);
    if (mounted)
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text("⚠️ Impact Detected! Alerting..."),
          backgroundColor: Colors.red));
    await Future.delayed(const Duration(seconds: 5));
    if (_isEmergency) {
      final user = FirebaseAuth.instance.currentUser;
      if (user != null)
        await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .update({
          'isEmergency': true,
          'lastActive': FieldValue.serverTimestamp()
        });
    }
  }

  Future<int> _calculateDailySteps(int sensorSteps) async {
    final prefs = await SharedPreferences.getInstance();
    final today = DateFormat("yyyy-MM-dd").format(DateTime.now());
    if (prefs.getString("last_date") != today) {
      await prefs.setString("last_date", today);
      await prefs.setInt("offset", sensorSteps);
      final user = FirebaseAuth.instance.currentUser;
      if (user != null)
        await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .update({'locationTrail': []});
    }
    return sensorSteps - (prefs.getInt("offset") ?? sensorSteps);
  }

  Future<void> _syncServer({Position? pos, int? stepsOverride}) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    final batteryLevel = await _battery.batteryLevel;
    final isCharging = (await _battery.batteryState) == BatteryState.charging;
    String batteryStatus = isCharging
        ? "Charging"
        : (batteryLevel < 20 ? "Low (~1h left)" : "Good");
    Map<String, dynamic> updateData = {
      'batteryLevel': batteryLevel,
      'batteryStatus': batteryStatus,
      'isCharging': isCharging,
      'steps': stepsOverride ?? _todaySteps,
      'activityStatus': _pedestrianStatus,
      'lastActive': FieldValue.serverTimestamp(),
      'isLocationShared': _isLocationShared,
    };
    if (_isLocationShared && pos != null) {
      updateData['latitude'] = pos.latitude;
      updateData['longitude'] = pos.longitude;
      updateData['speed'] = pos.speed;
      updateData['locationTrail'] = FieldValue.arrayUnion([
        {'lat': pos.latitude, 'lng': pos.longitude}
      ]);
    }
    await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .set(updateData, SetOptions(merge: true));
  }

  Map<String, dynamic> _detectActivity(String sensorStatus, double gpsSpeed) {
    double speedKmH = gpsSpeed * 3.6;
    if (speedKmH > 25.0)
      return {
        'text': 'Vehicle',
        'icon': Icons.directions_car,
        'color': AppColors.primary
      };
    if (sensorStatus == 'walking')
      return {
        'text': 'Walking',
        'icon': Icons.directions_walk,
        'color': Colors.green
      };
    if (speedKmH > 10.0)
      return {
        'text': 'Transport',
        'icon': Icons.directions_bus,
        'color': Colors.purple
      };
    return {
      'text': 'Resting',
      'icon': Icons.accessibility_new,
      'color': Colors.blueGrey
    };
  }

  void _showLeaderboard(List<dynamic> allMembers) {
    showModalBottomSheet(
        context: context,
        shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(25))),
        builder: (context) {
          return Container(
              padding: const EdgeInsets.all(20),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                const Text("🏆 Steps Leaderboard",
                    style:
                        TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                const SizedBox(height: 15),
                Expanded(
                    child: ListView.builder(
                        itemCount: allMembers.length,
                        itemBuilder: (context, index) {
                          var m = allMembers[index];
                          String name = _safeString(m['nickname'], "Member");
                          String steps = _safeString(m['steps'], "0");
                          return ListTile(
                              leading: CircleAvatar(
                                  backgroundColor: index == 0
                                      ? Colors.amber
                                      : Colors.grey.shade200,
                                  child: Text("${index + 1}",
                                      style: TextStyle(
                                          color: index == 0
                                              ? Colors.white
                                              : Colors.black))),
                              title: Text(name,
                                  style: TextStyle(
                                      fontWeight: index == 0
                                          ? FontWeight.bold
                                          : FontWeight.normal)),
                              trailing: Text(steps,
                                  style: const TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold)));
                        }))
              ]));
        });
  }

  void _signOut() async {
    await FirebaseAuth.instance.signOut();
    if (mounted)
      Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (_) => const LoginScreen()),
          (route) => false);
  }

  // ===============================================================
  // 🔥 BUILD METHOD (මෙතන තමයි අලුත් ඩිසයින් එකයි පරණ ලොජික් එකයි එකතු වෙන්නේ)
  // ===============================================================
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white, // Clean Look
      body: StreamBuilder<DocumentSnapshot>(
        stream: FirebaseFirestore.instance
            .collection('users')
            .doc(FirebaseAuth.instance.currentUser?.uid)
            .snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData || snapshot.data?.data() == null)
            return const Center(child: CircularProgressIndicator());
          var myData = snapshot.data!.data() as Map<String, dynamic>;
          String familyCode = _safeString(myData['familyCode'], "---");

          // Get Champion Data
          return StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance
                .collection('users')
                .where('familyCode', isEqualTo: familyCode)
                .snapshots(),
            builder: (context, familySnap) {
              if (!familySnap.hasData)
                return const Center(child: CircularProgressIndicator());
              var allMembers = familySnap.data!.docs.map((d) {
                var m = d.data() as Map<String, dynamic>;
                m['uid'] = d.id;
                return m;
              }).toList();
              allMembers
                  .sort((a, b) => (b['steps'] ?? 0).compareTo(a['steps'] ?? 0));
              var champion = allMembers.isNotEmpty ? allMembers[0] : null;
              var familyMembers =
                  allMembers.where((m) => m['uid'] != myData['uid']).toList();

              return Column(
                children: [
                  // ==========================================================
                  // 🔥 1. HEADER (GREEN BANNER + TROPHY + CUSTOMIZE + LOGOUT)
                  // ==========================================================
                  Container(
                    padding: const EdgeInsets.only(
                        top: 50, left: 20, right: 20, bottom: 30),
                    decoration: const BoxDecoration(
                      color: Color(0xFF0F8A65), // AuraX Green
                      borderRadius: BorderRadius.only(
                          bottomLeft: Radius.circular(40),
                          bottomRight: Radius.circular(40)),
                      boxShadow: [
                        BoxShadow(
                            color: Colors.black12,
                            blurRadius: 10,
                            offset: Offset(0, 5))
                      ],
                    ),
                    child: Column(
                      children: [
                        // Title & Code Row
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text("AuraX Protect",
                                      style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 22,
                                          fontWeight: FontWeight.bold)),
                                  Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 8, vertical: 2),
                                      decoration: BoxDecoration(
                                          color: Colors.white.withOpacity(0.2),
                                          borderRadius:
                                              BorderRadius.circular(10)),
                                      child: Text("Code: $familyCode",
                                          style: const TextStyle(
                                              color: Colors.white70,
                                              fontSize: 11))),
                                ]),
                            // Action Buttons (Customize & SignOut)
                            Row(children: [
                              IconButton(
                                  onPressed: () => ScaffoldMessenger.of(context)
                                      .showSnackBar(const SnackBar(
                                          content:
                                              Text("Customize Coming Soon!"))),
                                  icon: const Icon(Icons.tune,
                                      color: Colors.white)),
                              IconButton(
                                  onPressed: _signOut,
                                  icon: const Icon(Icons.logout,
                                      color: Colors.redAccent)),
                            ])
                          ],
                        ),
                        const SizedBox(height: 25),

                        // Champion Banner (Trophy)
                        if (champion != null)
                          GestureDetector(
                            onTap: () => _showLeaderboard(allMembers),
                            child: Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                  color: Colors.white.withOpacity(0.15),
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(
                                      color: Colors.white.withOpacity(0.2))),
                              child: Row(
                                children: [
                                  const Icon(Icons.emoji_events_rounded,
                                      color: Colors.amber, size: 36),
                                  const SizedBox(width: 12),
                                  Expanded(
                                      child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                        const Text("Step Champion 🏆",
                                            style: TextStyle(
                                                color: Colors.white70,
                                                fontSize: 10)),
                                        Text(
                                            _safeString(champion['nickname'],
                                                "Champion"),
                                            style: const TextStyle(
                                                color: Colors.white,
                                                fontSize: 18,
                                                fontWeight: FontWeight.bold),
                                            overflow: TextOverflow.ellipsis),
                                      ])),
                                  Text("${champion['steps'] ?? 0}",
                                      style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 28,
                                          fontWeight: FontWeight.bold)),
                                ],
                              ),
                            ),
                          )
                      ],
                    ),
                  ),

                  // ==========================================================
                  // 🔥 2. BODY CONTENT (STATS & LIST)
                  // ==========================================================
                  Expanded(
                    child: SingleChildScrollView(
                      physics: const BouncingScrollPhysics(),
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text("My Status",
                                    style: TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.bold)),
                                Row(children: [
                                  if (_isEmergency)
                                    ElevatedButton(
                                        onPressed: () {
                                          setState(() => _isEmergency = false);
                                          FirebaseFirestore.instance
                                              .collection('users')
                                              .doc(myData['uid'])
                                              .update({'isEmergency': false});
                                        },
                                        style: ElevatedButton.styleFrom(
                                            backgroundColor: Colors.green),
                                        child: const Text("I'm OK",
                                            style: TextStyle(
                                                color: Colors.white))),
                                  Switch(
                                      value: _isLocationShared,
                                      activeColor: const Color(0xFF0F8A65),
                                      onChanged: (val) {
                                        setState(() => _isLocationShared = val);
                                        _syncServer();
                                      }),
                                ]),
                              ]),

                          // My Stats Grid
                          _buildDetailedCard(myData, isMe: true),

                          const SizedBox(height: 20),
                          _buildAdSpace(), // Ad Space (Kept)
                          const SizedBox(height: 20),

                          const Text("Family Members",
                              style: TextStyle(
                                  fontSize: 18, fontWeight: FontWeight.bold)),
                          const SizedBox(height: 15),
                          if (familyMembers.isEmpty)
                            const Center(
                                child: Padding(
                                    padding: EdgeInsets.all(20),
                                    child: Text("No family members yet.",
                                        style: TextStyle(color: Colors.grey)))),

                          // Family List
                          ListView.builder(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: familyMembers.length,
                            itemBuilder: (context, i) {
                              double lat1 = (myData['latitude'] is num)
                                  ? (myData['latitude'] as num).toDouble()
                                  : 0.0;
                              double lng1 = (myData['longitude'] is num)
                                  ? (myData['longitude'] as num).toDouble()
                                  : 0.0;
                              double lat2 =
                                  (familyMembers[i]['latitude'] is num)
                                      ? (familyMembers[i]['latitude'] as num)
                                          .toDouble()
                                      : 0.0;
                              double lng2 =
                                  (familyMembers[i]['longitude'] is num)
                                      ? (familyMembers[i]['longitude'] as num)
                                          .toDouble()
                                      : 0.0;
                              familyMembers[i]['distanceDisplay'] =
                                  _getDistance(lat1, lng1, lat2, lng2);
                              return _buildDetailedCard(familyMembers[i],
                                  isMe: false);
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
        },
      ),
    );
  }

  // 🔥 HELPER WIDGETS (UNCHANGED LOGIC, NEW LOOK)
  Widget _buildAdSpace() {
    return Container(
        height: 70,
        width: double.infinity,
        decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(15),
            border: Border.all(color: Colors.grey.shade300)),
        child: const Center(
            child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.ad_units, color: Colors.grey),
          SizedBox(width: 8),
          Text("Ad Space",
              style: TextStyle(color: Colors.grey, fontWeight: FontWeight.bold))
        ])));
  }

  Widget _buildDetailedCard(Map<String, dynamic> data, {required bool isMe}) {
    var act = _detectActivity(_safeString(data['activityStatus'], 'unknown'),
        (data['speed'] is num ? (data['speed'] as num).toDouble() : 0.0));
    bool isShared = data['isLocationShared'] ?? true;
    bool isEmergency = data['isEmergency'] ?? false;
    String name = _safeString(data['nickname'], isMe ? "Me" : "Member");
    String battery = _safeString(data['batteryLevel'], "0");
    String steps = _safeString(data['steps'], "0");
    String dist = _safeString(data['distanceDisplay'], "--");
    String batStatus = _safeString(data['batteryStatus'], "");

    return InkWell(
      onLongPress: isMe ? null : () => _removeMember(data['uid'], name),
      child: Container(
        margin: const EdgeInsets.only(bottom: 15, top: 10),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
            color: isEmergency ? Colors.red.shade50 : Colors.white,
            border: isEmergency
                ? Border.all(color: Colors.red, width: 2)
                : Border.all(color: Colors.grey.shade100),
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 10)
            ]),
        child: Column(children: [
          if (isEmergency)
            const Padding(
                padding: EdgeInsets.only(bottom: 10),
                child: Text("⚠️ ALERT: CRASH DETECTED!",
                    style: TextStyle(
                        color: Colors.red, fontWeight: FontWeight.bold))),
          Row(children: [
            CircleAvatar(
                radius: 28,
                backgroundColor: AppColors.primary.withOpacity(0.1),
                backgroundImage: data['photoUrl'] != null
                    ? CachedNetworkImageProvider(data['photoUrl'])
                    : null,
                child: data['photoUrl'] == null
                    ? Text(name.isNotEmpty ? name[0].toUpperCase() : "U",
                        style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: AppColors.primary))
                    : null),
            const SizedBox(width: 15),
            Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                  Text(isMe ? "Me ($name)" : name,
                      style: const TextStyle(
                          fontSize: 18, fontWeight: FontWeight.bold)),
                  if (!isMe && !isShared)
                    const Text("Location Paused",
                        style: TextStyle(
                            color: Colors.redAccent,
                            fontSize: 12,
                            fontWeight: FontWeight.bold)),
                  if (batStatus.isNotEmpty)
                    Text(batStatus,
                        style:
                            const TextStyle(fontSize: 10, color: Colors.grey))
                ])),
            if (isMe || isShared)
              IconButton(
                  onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => MemberMapScreen(userData: data))),
                  icon: Icon(Icons.map_outlined,
                      color: isEmergency ? Colors.red : AppColors.primary,
                      size: 30))
            else
              const Icon(Icons.location_off, color: Colors.grey)
          ]),
          const Divider(height: 25),
          Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
            _stat(
                data['isCharging'] == true ? Icons.bolt : Icons.battery_std,
                "$battery%",
                "Battery",
                data['isCharging'] == true
                    ? Colors.amber
                    : (int.parse(battery) < 20 ? Colors.red : Colors.green)),
            _stat(Icons.directions_walk, steps, "Steps", AppColors.primary),
            if (!isMe)
              _stat(Icons.near_me, isShared ? dist : "--", "Dist",
                  Colors.blueGrey),
            _stat(act['icon'], act['text'], "Activity", act['color'])
          ])
        ]),
      ),
    );
  }

  Widget _stat(IconData i, String v, String l, Color c) => Column(children: [
        Icon(i, color: c, size: 24),
        const SizedBox(height: 4),
        Text(v,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
        Text(l, style: const TextStyle(fontSize: 10, color: Colors.grey))
      ]);

  String _getDistance(double lat1, double lon1, double lat2, double lon2) {
    if (lat1 == 0 || lon1 == 0 || lat2 == 0 || lon2 == 0) return "--";
    double dist = Geolocator.distanceBetween(lat1, lon1, lat2, lon2);
    return dist < 1000
        ? "${dist.toStringAsFixed(0)}m"
        : "${(dist / 1000).toStringAsFixed(1)}km";
  }

  void _removeMember(String uid, String name) {
    showDialog(
        context: context,
        builder: (c) => AlertDialog(
                title: Text("Remove $name?"),
                content: const Text("Remove user from family?"),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(c),
                      child: const Text("Cancel")),
                  TextButton(
                      onPressed: () async {
                        await FirebaseFirestore.instance
                            .collection('users')
                            .doc(uid)
                            .update({'familyCode': null});
                        Navigator.pop(c);
                      },
                      child: const Text("Remove",
                          style: TextStyle(color: Colors.red)))
                ]));
  }
}
