import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:geolocator/geolocator.dart';
import 'package:battery_plus/battery_plus.dart';
import 'package:pedometer/pedometer.dart';
import 'package:permission_handler/permission_handler.dart';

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

    await _requestPermissions();

    // 1. Battery Logic
    _batteryStream =
        _battery.onBatteryStateChanged.listen((BatteryState state) async {
      int level = await _battery.batteryLevel;
      bool isCharging = state == BatteryState.charging;
      await _updateUserData({'batteryLevel': level, 'isCharging': isCharging});
    });

    // 2. Advanced Location & Activity Logic
    _positionStream = Geolocator.getPositionStream(
      locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high, distanceFilter: 10),
    ).listen((Position position) async {
      // 🔥 Calculate Speed (m/s to km/h)
      double speedKmh = position.speed * 3.6;
      String activityStatus = "Resting";

      // Time Check for Sleeping (10 PM - 6 AM)
      int hour = DateTime.now().hour;
      bool isNight = hour >= 22 || hour < 6;

      if (speedKmh > 15) {
        activityStatus = "Driving 🚗"; // වාහනයක
      } else if (speedKmh > 2) {
        activityStatus = "Walking 🚶"; // ඇවිදිනවා
      } else {
        activityStatus =
            isNight ? "Sleeping 😴" : "Resting 🧘"; // නිදි ද නිකන් ද
      }

      await _updateUserData({
        'latitude': position.latitude,
        'longitude': position.longitude,
        'speed': speedKmh,
        'status': activityStatus,
        'lastLogin': FieldValue.serverTimestamp(),
        'localTime': DateTime.now().toString(), // Location Time
      });
    });

    // 3. Step Counter
    try {
      _stepStream = Pedometer.stepCountStream.listen((StepCount event) async {
        await _updateUserData({'steps': event.steps});
      });
    } catch (e) {
      print("Step Error: $e");
    }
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
    await [Permission.location, Permission.activityRecognition].request();
  }
}
