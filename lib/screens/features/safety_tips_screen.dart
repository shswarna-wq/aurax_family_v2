import 'package:flutter/material.dart';
import '../../core/app_colors.dart';

class SafetyTipsScreen extends StatelessWidget {
  const SafetyTipsScreen({super.key});

  final List<Map<String, dynamic>> _protocols = const [
    {
      "id": "01",
      "title": "Anti-Kidnapping Protocol",
      "desc": "How to escape zip ties and duct tape.",
      "color": Colors.redAccent,
      "icon": Icons.lock_open,
      "details":
          "1. ZIP TIES: Raise hands above head, bring them down violently against your hip bone. The lock mechanism is the weak point.\n\n2. DUCT TAPE: Do not pull apart. Lean forward, put mouth on tape, chew a small hole, then rip sideways."
    },
    {
      "id": "02",
      "title": "Digital Ghost Mode",
      "desc": "Disappear from stalkers online.",
      "color": Colors.purpleAccent,
      "icon": Icons.vpn_key,
      "details":
          "1. Turn off 'Precise Location' in settings for social apps.\n2. Use a burner email for signups.\n3. Audit your Google Maps timeline and delete history."
    },
    {
      "id": "03",
      "title": "Active Shooter / Attack",
      "desc": "Run. Hide. Fight.",
      "color": Colors.orangeAccent,
      "icon": Icons.run_circle,
      "details":
          "1. RUN: If there is an escape path, attempt to evacuate.\n2. HIDE: Lock the door, barricade with heavy furniture, silence phone.\n3. FIGHT: As a last resort, act with physical aggression. Throw items."
    },
    {
      "id": "04",
      "title": "Medical - Heart Attack",
      "desc": "What to do in first 2 minutes.",
      "color": Colors.greenAccent,
      "icon": Icons.monitor_heart,
      "details":
          "1. Call Emergency immediately.\n2. Have the person sit down, knees bent.\n3. Aspirin: If not allergic, chew one 300mg aspirin (chewing works faster than swallowing)."
    }
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text("Survival Protocols v2.0",
            style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 0,
      ),
      body: ListView.builder(
        padding: const EdgeInsets.all(20),
        itemCount: _protocols.length,
        itemBuilder: (context, index) {
          final p = _protocols[index];
          return Container(
            margin: const EdgeInsets.only(bottom: 20),
            decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                      color: p['color'].withOpacity(0.1),
                      blurRadius: 15,
                      offset: const Offset(0, 5))
                ],
                border: Border.all(color: p['color'].withOpacity(0.2))),
            child: ExpansionTile(
              leading: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                    color: p['color'].withOpacity(0.1), shape: BoxShape.circle),
                child: Icon(p['icon'], color: p['color']),
              ),
              title: Text(p['title'],
                  style: const TextStyle(
                      fontWeight: FontWeight.bold, fontSize: 16)),
              subtitle: Text(p['desc'],
                  style: TextStyle(fontSize: 12, color: Colors.grey[600])),
              childrenPadding: const EdgeInsets.all(20),
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(15),
                  decoration: BoxDecoration(
                      color: Colors.grey.shade50,
                      borderRadius: BorderRadius.circular(10)),
                  child: Text(p['details'],
                      style: const TextStyle(
                          fontSize: 15, height: 1.6, color: Colors.black87)),
                )
              ],
            ),
          );
        },
      ),
    );
  }
}
