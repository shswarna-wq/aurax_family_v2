import 'package:flutter/material.dart';
import '../../core/app_colors.dart';

// 🔥 IMPORT ALL 5 TABS
import '../tabs/home_tab.dart'; // Home
import '../tabs/connect_tab.dart'; // Connect
import '../tabs/feed_tab.dart'; // Feed
import '../tabs/meds_tab.dart'; // Meds
import '../tabs/safety_tab.dart'; // Safety

class MainNavigation extends StatefulWidget {
  const MainNavigation({super.key});

  @override
  State<MainNavigation> createState() => _MainNavigationState();
}

class _MainNavigationState extends State<MainNavigation> {
  // 🔥 Default start index = 2 (ඒ කියන්නේ Home Tab එකෙන් පටන් ගන්නේ)
  int _selectedIndex = 2;

  // 🔥 SCREEN LIST (New Order)
  final List<Widget> _screens = [
    const SafetyTab(), // 0: Safety (First)
    const FeedTab(), // 1: Feed
    const HomeTabScreen(), // 2: Home (Middle - Center of Attention)
    const MedsTab(), // 3: Meds
    const ConnectTab(), // 4: Connect
  ];

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _selectedIndex,
        children: _screens,
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: const Color(0xFF0F8A65),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.2),
              blurRadius: 10,
              offset: const Offset(0, -2),
            ),
          ],
        ),
        child: BottomNavigationBar(
          currentIndex: _selectedIndex,
          onTap: _onItemTapped,
          backgroundColor: const Color(0xFF0F8A65),
          selectedItemColor: Colors.white,
          unselectedItemColor: Colors.white60,
          type: BottomNavigationBarType.fixed,
          showUnselectedLabels: true,
          selectedFontSize: 12,
          unselectedFontSize: 10,
          elevation: 0,

          // 🔥 NEW ICON ORDER (Screens වල Order එකටම මැච් වෙන්න ඕනේ)
          items: const [
            BottomNavigationBarItem(
              icon: Icon(Icons.shield_rounded), // Safety First
              label: 'Safety',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.dynamic_feed_rounded),
              label: 'Feed',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.home_rounded, size: 30), // Home Middle (ලොකුවට)
              label: 'Home',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.medication_rounded),
              label: 'Meds',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.hub_rounded),
              label: 'Connect',
            ),
          ],
        ),
      ),
    );
  }
}
