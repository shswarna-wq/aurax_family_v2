import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'features/auth/login_screen.dart';

void main() async {
  // Flutter Engine එක සූදානම් කිරීම
  WidgetsFlutterBinding.ensureInitialized();

  try {
    // Firebase පණ ගැන්වීම (Error එකක් ආවත් ඇප් එක හිර වෙන්නේ නෑ)
    await Firebase.initializeApp().timeout(const Duration(seconds: 10));
    print("Firebase Success!");
  } catch (e) {
    print("Firebase Error or Timeout: $e");
  }

  runApp(const AuraXApp());
}

class AuraXApp extends StatelessWidget {
  const AuraXApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'AuraX',
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: const Color(0xFF00695C), // අපේ Green Theme එක
      ),
      home: const LoginScreen(),
    );
  }
}
