import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

// Services & Screens
import 'services/tracking_service.dart';
import 'screens/auth/login_screen.dart';
import 'screens/auth/role_selection_screen.dart';
import 'screens/dashboard/main_navigation.dart';
import 'core/app_theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();

  // 🔥 Start Background Service
  try {
    await initializeService();
  } catch (e) {
    print("Service Error: $e");
  }

  runApp(const AuraXApp());
}

class AuraXApp extends StatelessWidget {
  const AuraXApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'AuraX Family Safety',
      theme: AppTheme.lightTheme,
      home: StreamBuilder<User?>(
        stream: FirebaseAuth.instance.authStateChanges(),
        builder: (context, authSnapshot) {
          // 1. Auth Loading...
          if (authSnapshot.connectionState == ConnectionState.waiting) {
            return const Scaffold(
                body: Center(child: CircularProgressIndicator()));
          }

          // 2. User Logged In?
          if (authSnapshot.hasData && authSnapshot.data != null) {
            return StreamBuilder<DocumentSnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('users')
                  .doc(authSnapshot.data!.uid)
                  .snapshots(),
              builder: (context, userSnapshot) {
                // Firestore Loading...
                if (userSnapshot.connectionState == ConnectionState.waiting) {
                  return const Scaffold(
                      body: Center(child: CircularProgressIndicator()));
                }

                // 3. User Data Logic (The Gatekeeper)
                if (userSnapshot.hasData &&
                    userSnapshot.data != null &&
                    userSnapshot.data!.exists) {
                  Map<String, dynamic>? data =
                      userSnapshot.data!.data() as Map<String, dynamic>?;

                  if (data != null) {
                    // Check if setup is COMPLETE (Has Nickname & Code)
                    if (data.containsKey('familyCode') &&
                        data['familyCode'] != null &&
                        data['familyCode'].toString().isNotEmpty &&
                        data.containsKey('nickname') &&
                        data['nickname'] != null &&
                        data['nickname'].toString().isNotEmpty) {
                      // ✅ All good -> Dashboard
                      return const MainNavigation();
                    }

                    // ⚠️ SETUP INCOMPLETE:
                    // If we are here, user is logged in but missing Name/Role.
                    // We need to pass the existing 'role' and 'familyCode' to RoleSelectionScreen
                    // so it doesn't get confused.

                    String? existingCode = data['familyCode'];
                    String? role = data['role'];

                    // If role is 'member', we treat it as Join Mode.
                    // If 'admin', treat as Create Mode (isJoinMode = false).
                    bool isJoin = (role == 'member');

                    return RoleSelectionScreen(
                      isJoinMode: isJoin,
                      familyCode: existingCode,
                    );
                  }
                }

                // ❌ No Data at all -> Treat as fresh start (Create Mode default)
                return const RoleSelectionScreen(
                  isJoinMode: false,
                  familyCode: null,
                );
              },
            );
          }

          // 4. Not Logged In -> Login Screen
          return const LoginScreen();
        },
      ),
    );
  }
}
