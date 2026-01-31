import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:animate_do/animate_do.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class SafetyTab extends StatelessWidget {
  const SafetyTab({super.key});

  @override
  Widget build(BuildContext context) {
    final User? user = FirebaseAuth.instance.currentUser;
    final String currentMonth = DateFormat('MMMM yyyy').format(DateTime.now());
    final int today = DateTime.now().day;

    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .doc(user?.uid)
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData)
          return const Center(child: CircularProgressIndicator());

        var userData = snapshot.data!.data() as Map<String, dynamic>;
        bool isParent = userData['role'] == 'Member'; // දෙමව්පියන්ට විතරයි

        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              children: [
                Text("Safety Center",
                    style: GoogleFonts.poppins(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: const Color(0xFF004D40))),
                const SizedBox(height: 20),

                // Time Card
                FadeInDown(
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                        gradient: const LinearGradient(
                            colors: [Color(0xFF00695C), Color(0xFF004D40)]),
                        borderRadius: BorderRadius.circular(20)),
                    child: Column(children: [
                      Text(DateFormat('hh:mm a').format(DateTime.now()),
                          style: GoogleFonts.poppins(
                              fontSize: 40,
                              fontWeight: FontWeight.bold,
                              color: Colors.white)),
                      Text(DateFormat('EEEE, d MMMM').format(DateTime.now()),
                          style: GoogleFonts.poppins(
                              fontSize: 16, color: Colors.white70)),
                    ]),
                  ),
                ),
                const SizedBox(height: 30),

                // 🔥 SOS Button (Parents Only)
                if (isParent) ...[
                  Center(
                    child: AvatarGlow(
                      child: Material(
                        elevation: 10.0,
                        shape: const CircleBorder(),
                        child: CircleAvatar(
                          backgroundColor: const Color(0xFFD32F2F),
                          radius: 60.0,
                          child: InkWell(
                            borderRadius: BorderRadius.circular(100),
                            onTap: () {
                              ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                      content: Text("🚨 SOS ALERT SENT!"),
                                      backgroundColor: Colors.red));
                              FirebaseFirestore.instance
                                  .collection('users')
                                  .doc(user!.uid)
                                  .update({'isSOS': true});
                            },
                            child: const Icon(Icons.touch_app,
                                size: 50, color: Colors.white),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text("TAP FOR SOS",
                      style: GoogleFonts.poppins(
                          color: Colors.red, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 30),
                ],

                // Calendar
                Text("Calendar",
                    style: GoogleFonts.poppins(
                        fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(15),
                  decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20)),
                  child: Column(children: [
                    Text(currentMonth,
                        style:
                            GoogleFonts.poppins(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 10),
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 7,
                              mainAxisSpacing: 5,
                              crossAxisSpacing: 5),
                      itemCount: 30,
                      itemBuilder: (context, index) {
                        int day = index + 1;
                        bool isToday = day == today;
                        return Container(
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                              color: isToday
                                  ? const Color(0xFF00695C)
                                  : Colors.transparent,
                              shape: BoxShape.circle),
                          child: Text("$day",
                              style: TextStyle(
                                  color:
                                      isToday ? Colors.white : Colors.black)),
                        );
                      },
                    ),
                  ]),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class AvatarGlow extends StatefulWidget {
  final Widget child;
  const AvatarGlow({required this.child, super.key});
  @override
  State<AvatarGlow> createState() => _AvatarGlowState();
}

class _AvatarGlowState extends State<AvatarGlow>
    with SingleTickerProviderStateMixin {
  late AnimationController _c;
  @override
  void initState() {
    _c = AnimationController(vsync: this, duration: const Duration(seconds: 1))
      ..repeat(reverse: true);
    super.initState();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ScaleTransition(
      scale: Tween(begin: 0.95, end: 1.05).animate(_c), child: widget.child);
}
