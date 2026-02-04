import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

// ✅ උඹේ ෆයිල් වල හැටියට මේ Imports හරියටම තියෙන්න ඕනේ
import 'services/tracking_service.dart';
import 'screens/auth/login_screen.dart';
import 'screens/auth/role_selection_screen.dart';
import 'screens/dashboard/main_navigation.dart';
import 'core/app_theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // 1. Firebase පණගන්වනවා
  await Firebase.initializeApp();

  // 2. Background Service (Safety) රන් කරනවා
  try {
    await initializeService();
    debugPrint("✅ Background Service Started");
  } catch (e) {
    debugPrint("⚠️ Service Error: $e");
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

      // ✅ උඹේ පරණ Theme එක
      theme: AppTheme.lightTheme,

      // 🛡️ GATEKEEPER: User ලොග් වෙලාද, Profile හැදිලද කියලා බලන තැන
      home: StreamBuilder<User?>(
        stream: FirebaseAuth.instance.authStateChanges(),
        builder: (context, authSnapshot) {
          // A. තාම චෙක් කරනවා නම් (Loading)
          if (authSnapshot.connectionState == ConnectionState.waiting) {
            return const Scaffold(
                body: Center(child: CircularProgressIndicator()));
          }

          // B. යූසර් ලොග් වෙලා ඉන්නවා නම් -> විස්තර (Profile) චෙක් කරනවා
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

                // ⚠️ Error එකක් ආවොත් (නෙට් නැති ප්‍රශ්න) - මේක තමයි මම අලුතින් දැම්මේ
                if (userSnapshot.hasError) {
                  return Scaffold(
                    body: Center(
                      child: Text(
                          "Connection Error. Please check internet.\n${userSnapshot.error}"),
                    ),
                  );
                }

                // C. ඩේටා තියෙනවා නම් විතරක් ඉස්සරහට යමු
                if (userSnapshot.hasData &&
                    userSnapshot.data != null &&
                    userSnapshot.data!.exists) {
                  Map<String, dynamic>? data =
                      userSnapshot.data!.data() as Map<String, dynamic>?;

                  if (data != null) {
                    // ✅ COMPLETE PROFILE CHECK
                    // ෆැමිලි කෝඩ් එකයි, නමයි දෙකම තියෙනවා නම් Dashboard එකට යවමු
                    bool hasCode = data.containsKey('familyCode') &&
                        data['familyCode'] != null &&
                        data['familyCode'].toString().isNotEmpty;

                    bool hasName = data.containsKey('nickname') &&
                        data['nickname'] != null &&
                        data['nickname'].toString().isNotEmpty;

                    if (hasCode && hasName) {
                      return const MainNavigation();
                    }

                    // ⚠️ INCOMPLETE PROFILE (භාගෙට හදපු එකවුන්ට්)
                    // Role එක බලලා, ඉතුරු ටික පුරවන්න RoleSelection එකට යවමු

                    String? role = data['role'];
                    String? existingCode = data['familyCode'];

                    // Role එක 'member' නම් Join Mode එකට, නැත්නම් Create Mode එකට
                    bool isJoin = (role == 'member');

                    return RoleSelectionScreen(
                      isJoinMode: isJoin,
                      familyCode: existingCode,
                    );
                  }
                }

                // 🔴 ඩේටා මොකුත් නෑ (අලුත්ම යූසර් කෙනෙක්)
                // මුල ඉඳන් හදන්න Role Selection එකට යවමු
                return const RoleSelectionScreen(
                  isJoinMode: false,
                  familyCode: null,
                );
              },
            );
          }

          // D. යූසර් ලොග් වෙලා නැත්නම් -> Login Screen එකට
          return const LoginScreen();
        },
      ),
    );
  }
}
