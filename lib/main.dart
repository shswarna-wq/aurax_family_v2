import 'screens/dashboard/main_navigation.dart';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

// 🔥 අපේ ෆයිල් ටික
import 'screens/auth/login_screen.dart';
import 'screens/auth/role_selection_screen.dart';
import 'screens/dashboard/dashboard_screen.dart'; // පසුව මෙතනට main_navigation.dart දාමු
import 'core/app_theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  runApp(const AuraXApp());
}

class AuraXApp extends StatelessWidget {
  const AuraXApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'AuraX Family Safety',
      theme: AppTheme.lightTheme, // අපි හදපු Theme එක
      home: StreamBuilder<User?>(
        stream: FirebaseAuth.instance.authStateChanges(),
        builder: (context, authSnapshot) {
          // 1. Auth Connection එක ලෝඩ් වෙනකම්
          if (authSnapshot.connectionState == ConnectionState.waiting) {
            return const Scaffold(
                body: Center(child: CircularProgressIndicator()));
          }

          // 2. යූසර් ලොග් වෙලා ඉන්නවා නම් (Logged In)
          if (authSnapshot.hasData) {
            return StreamBuilder<DocumentSnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('users')
                  .doc(authSnapshot.data!.uid)
                  .snapshots(),
              builder: (context, userSnapshot) {
                // Firestore Data ලෝඩ් වෙනකම්
                if (userSnapshot.connectionState == ConnectionState.waiting) {
                  return const Scaffold(
                      body: Center(child: CircularProgressIndicator()));
                }

                // යූසර්ගේ Profile එක Firestore එකේ නැත්නම් -> Role Selection
                if (!userSnapshot.hasData || !userSnapshot.data!.exists) {
                  return const RoleSelectionScreen();
                }

                final userData =
                    userSnapshot.data!.data() as Map<String, dynamic>;

                // 🔥 Master Check:
                // Role එක හෝ Nickname එක හිස් නම්, ආයේ Setup එකට යවනවා.
                // මේකෙන් අර "නම දාන්න කලින් ඇප් එක වැහුවොත්" වෙන අවුල හරි යනවා.
                if (userData['role'] == null ||
                    userData['role'] == '' ||
                    userData['nickname'] == null ||
                    userData['nickname'] == '') {
                  return const RoleSelectionScreen();
                }

                // ✅ හැමදේම හරි නම් (Role + Nickname තියෙනවා නම්) -> Dashboard එකට
                return const MainNavigation();
              },
            );
          }

          // 3. යූසර් ලොග් වෙලා නැත්නම් -> Login Screen
          return const LoginScreen();
        },
      ),
    );
  }
}
