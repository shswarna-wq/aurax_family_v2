import 'dart:async';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_background_service/flutter_background_service.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:geolocator/geolocator.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:battery_plus/battery_plus.dart';

// 🔥 BACKGROUND ENGINE (FIXED & OPTIMIZED)
Future<void> initializeService() async {
  final service = FlutterBackgroundService();

  // 1. Notification Setup
  const AndroidNotificationChannel channel = AndroidNotificationChannel(
    'aurax_tracking',
    'AuraX Tracking',
    description: 'Background tracking service for AuraX',
    importance: Importance.low,
  );

  final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
      FlutterLocalNotificationsPlugin();

  await flutterLocalNotificationsPlugin
      .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>()
      ?.createNotificationChannel(channel);

  // 2. Configure Service
  await service.configure(
    androidConfiguration: AndroidConfiguration(
      onStart: onStart,
      autoStart: true,
      isForegroundMode: true,
      notificationChannelId: 'aurax_tracking',
      initialNotificationTitle: 'AuraX Protect',
      initialNotificationContent: 'Protection active in background',
      foregroundServiceNotificationId: 888,
    ),
    iosConfiguration: IosConfiguration(
      autoStart: true,
      onForeground: onStart,
      onBackground: onIosBackground,
    ),
  );
}

@pragma('vm:entry-point')
Future<bool> onIosBackground(ServiceInstance service) async {
  return true;
}

@pragma('vm:entry-point')
void onStart(ServiceInstance service) async {
  DartPluginRegistrant.ensureInitialized();
  await Firebase.initializeApp();

  // 🔥 Fix 1: Use 'medium' (Safe for all devices)
  final LocationSettings locationSettings = const LocationSettings(
    accuracy: LocationAccuracy.medium,
    distanceFilter: 20,
  );

  Geolocator.getPositionStream(locationSettings: locationSettings)
      .listen((Position position) async {
    // 🔥 Fix 2: Update Notification Correctly (No Crash)
    if (service is AndroidServiceInstance) {
      service.setForegroundNotificationInfo(
        title: "AuraX Protect",
        content:
            "Updating Location: ${position.latitude.toStringAsFixed(4)}, ${position.longitude.toStringAsFixed(4)}",
      );
    }

    await _updateServer(position);
  });
}

Future<void> _updateServer(Position pos) async {
  try {
    User? user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      final battery = Battery();
      int batteryLevel = await battery.batteryLevel;

      await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .update({
        'latitude': pos.latitude,
        'longitude': pos.longitude,
        'speed': pos.speed,
        'batteryLevel': batteryLevel,
        'lastActive': FieldValue.serverTimestamp(),
      });
      print("🔥 Background Update: ${pos.latitude}");
    }
  } catch (e) {
    print("Background Error: $e");
  }
}
