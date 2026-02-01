import 'package:flutter/material.dart';
import '../../core/app_colors.dart';
import '../tabs/home_tab.dart';
import '../tabs/safety_tab.dart';
import '../tabs/connect_tab.dart';
import '../tabs/feed_tab.dart';
import '../tabs/meds_tab.dart';

class MainNavigation extends StatefulWidget {
  const MainNavigation({super.key});

  @override
  State<MainNavigation> createState() => _MainNavigationState();
}

class _MainNavigationState extends State<MainNavigation> {
  int _currentIndex = 2; // Home

  final List<Widget> _screens = [
    const SafetyTab(),
    const ConnectTab(),
    const HomeTab(),
    const FeedTab(),
    const MedsTab(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _screens[_currentIndex],

      // 🔥 Full Green Bottom Bar Logic
      bottomNavigationBar: NavigationBarTheme(
        data: NavigationBarThemeData(
          backgroundColor: AppColors.primary, // සම්පූර්ණ Bar එකම කොළ පාටයි
          indicatorColor:
              Colors.white.withOpacity(0.2), // Select වුණාම වටේට එන රවුම
          iconTheme: MaterialStateProperty.all(
              const IconThemeData(color: Colors.white)), // අයිකන් සුදු පාටයි
          labelTextStyle: MaterialStateProperty.all(const TextStyle(
              color: Colors.white, fontSize: 11, fontWeight: FontWeight.w500)),
        ),
        child: NavigationBar(
          height: 70, // උස පොඩ්ඩක් වැඩි කළා ලස්සනට
          selectedIndex: _currentIndex,
          onDestinationSelected: (index) =>
              setState(() => _currentIndex = index),
          destinations: const [
            NavigationDestination(icon: Icon(Icons.security), label: 'Safety'),
            NavigationDestination(icon: Icon(Icons.link), label: 'Connect'),
            NavigationDestination(icon: Icon(Icons.home_filled), label: 'Home'),
            NavigationDestination(icon: Icon(Icons.newspaper), label: 'Feed'),
            NavigationDestination(
                icon: Icon(Icons.medical_services), label: 'Meds'),
          ],
        ),
      ),
    );
  }
}
