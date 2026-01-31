import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:geolocator/geolocator.dart';
import 'package:battery_plus/battery_plus.dart';
import 'package:pedometer/pedometer.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:geocoding/geocoding.dart';
import 'package:shared_preferences/shared_preferences.dart'; // 🔥 Memory thiyaganna
import 'package:intl/intl.dart';

class SensorService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final Battery _battery = Battery();

  StreamSubscription? _positionStream;
  StreamSubscription? _batteryStream;
  StreamSubscription? _stepStream;

  Future<void> startTracking() async {
    User? user = _auth.currentUser;
    if (user == null) return;

    // 🔥 Permissions ayeth check karanawa
    await _requestPermissions();

    // 1. Battery & Charging
    _batteryStream =
        _battery.onBatteryStateChanged.listen((BatteryState state) async {
      int level = await _battery.batteryLevel;
      bool isCharging = state == BatteryState.charging;
      await _updateUserData({'batteryLevel': level, 'isCharging': isCharging});
    });

    // 2. Location & Address (Fixed "Locating..." issue)
    LocationSettings locationSettings = const LocationSettings(
      accuracy: LocationAccuracy.high,
      distanceFilter: 10, // Meter 10k giyama update wenawa
    );

    _positionStream =
        Geolocator.getPositionStream(locationSettings: locationSettings).listen(
            (Position position) async {
      String address = "Unknown Location";

      try {
        // Lat, Lng walin Address eka gannawa
        List<Placemark> placemarks = await placemarkFromCoordinates(
            position.latitude, position.longitude);
        if (placemarks.isNotEmpty) {
          address =
              "${placemarks.first.locality}, ${placemarks.first.country}"; // Ex: Malabe, Sri Lanka
        }
      } catch (e) {
        // Address ganna bari unoth Lat/Lng pennanawa
        address =
            "${position.latitude.toStringAsFixed(4)}, ${position.longitude.toStringAsFixed(4)}";
      }

      // Speed check
      double speedKmh = position.speed * 3.6;
      String status = (speedKmh > 15)
          ? "Driving 🚗"
          : (speedKmh > 2 ? "Walking 🚶" : "Active");

      await _updateUserData({
        'latitude': position.latitude,
        'longitude': position.longitude,
        'address': address, // 🔥 Address save wenawa
        'speed': speedKmh,
        'status': status,
        'lastLogin': FieldValue.serverTimestamp(),
      });
    }, onError: (e) {
      print("Location Error: $e");
    });

    // 🔥 3. Step Counter with Midnight Reset Logic
    _initPedometer();
  }

  // --- Step Reset Logic ---
  void _initPedometer() {
    _stepStream = Pedometer.stepCountStream.listen((StepCount event) async {
      int todaySteps = await _calculateDailySteps(event.steps);
      await _updateUserData({'steps': todaySteps});
    }, onError: (error) {
      print("Pedometer Error: $error");
    });
  }

  Future<int> _calculateDailySteps(int sensorSteps) async {
    SharedPreferences prefs = await SharedPreferences.getInstance();

    // Ada dawasa gannawa (Ex: "2023-10-25")
    String todayDate = DateFormat('yyyy-MM-dd').format(DateTime.now());
    String? lastSavedDate = prefs.getString('last_step_date');
    int savedOffset = prefs.getInt('step_offset') ?? 0;

    // Dawasa maru wela nam, aluth dawasak patan gannawa
    if (lastSavedDate != todayDate) {
      savedOffset = sensorSteps; // Ada udeta thibba gana "Offset" ekata danawa
      await prefs.setString('last_step_date', todayDate);
      await prefs.setInt('step_offset', savedOffset);
    }

    // Ada dawase steps = Sensor eke gana - Udeta thibba gana
    int dailySteps = sensorSteps - savedOffset;
    return dailySteps < 0 ? 0 : dailySteps;
  }

  void stopTracking() {
    _positionStream?.cancel();
    _batteryStream?.cancel();
    _stepStream?.cancel();
  }

  Future<void> _updateUserData(Map<String, dynamic> data) async {
    User? user = _auth.currentUser;
    if (user != null) {
      await _firestore.collection('users').doc(user.uid).update(data);
    }
  }

  Future<void> _requestPermissions() async {
    Map<Permission, PermissionStatus> statuses = await [
      Permission.location,
      Permission.activityRecognition,
    ].request();

    if (statuses[Permission.location]!.isDenied) {
      // Location nathuwa wada karanna baha
      print("Location Permission Denied");
    }
  }
}
