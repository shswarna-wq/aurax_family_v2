import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'dart:math';
import '../../core/app_colors.dart';

class HomeTab extends StatelessWidget {
  const HomeTab({super.key});

  // 🔥 Distance Logic
  String _calculateDistance(
      dynamic lat1, dynamic lon1, dynamic lat2, dynamic lon2) {
    if (lat1 == null || lon1 == null || lat2 == null || lon2 == null)
      return "--";
    double dLat1 = double.tryParse(lat1.toString()) ?? 0.0;
    double dLat2 = double.tryParse(lat2.toString()) ?? 0.0;
    if (dLat1 == 0.0 || dLat2 == 0.0) return "--";

    var p = 0.017453292519943295;
    var c = cos;
    var a = 0.5 -
        c((dLat2 - dLat1) * p) / 2 +
        c(dLat1 * p) *
            c(dLat2 * p) *
            (1 -
                c((double.tryParse(lon2.toString()) ??
                        0.0 - (double.tryParse(lon1.toString()) ?? 0.0)) *
                    p)) /
            2;
    double dist = 12742 * asin(sqrt(a));

    return dist < 1
        ? "${(dist * 1000).toStringAsFixed(0)}m"
        : "${dist.toStringAsFixed(1)}km";
  }

  // 🔥 Mood Icons
  IconData _getMoodIcon(String mood) {
    switch (mood.toLowerCase()) {
      case 'happy':
        return Icons.sentiment_very_satisfied;
      case 'tired':
        return Icons.battery_alert;
      case 'sick':
        return Icons.sick;
      case 'working':
        return Icons.work;
      case 'traveling':
        return Icons.flight;
      default:
        return Icons.sentiment_satisfied;
    }
  }

  Color _getMoodColor(String mood) {
    switch (mood.toLowerCase()) {
      case 'happy':
        return Colors.green;
      case 'tired':
        return Colors.orange;
      case 'sick':
        return Colors.red;
      case 'working':
        return Colors.blue;
      default:
        return AppColors.primary;
    }
  }

  // 🔥 Profile Image Builder
  Widget _buildProfileImage(String? url, String name, double radius) {
    if (url != null && url.isNotEmpty) {
      return CircleAvatar(
        radius: radius,
        backgroundImage: NetworkImage(url),
        backgroundColor: Colors.transparent,
      );
    }
    return CircleAvatar(
      radius: radius,
      backgroundColor: AppColors.primary.withOpacity(0.2),
      child: Text(name.isNotEmpty ? name[0].toUpperCase() : 'U',
          style: TextStyle(
              fontSize: radius,
              fontWeight: FontWeight.bold,
              color: AppColors.primary)),
    );
  }

  // 🔥 Mood Selector
  void _showMoodSelector(BuildContext context, String uid) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) {
        return Container(
          padding: const EdgeInsets.all(25),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text("How are you feeling?",
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 20),
              Wrap(
                spacing: 20,
                runSpacing: 20,
                alignment: WrapAlignment.center,
                children: [
                  _moodBtn(context, uid, "Happy",
                      Icons.sentiment_very_satisfied, Colors.green),
                  _moodBtn(context, uid, "Tired", Icons.battery_alert,
                      Colors.orange),
                  _moodBtn(context, uid, "Sick", Icons.sick, Colors.red),
                  _moodBtn(context, uid, "Working", Icons.work, Colors.blue),
                  _moodBtn(
                      context, uid, "Traveling", Icons.flight, Colors.purple),
                ],
              )
            ],
          ),
        );
      },
    );
  }

  Widget _moodBtn(BuildContext context, String uid, String mood, IconData icon,
      Color color) {
    return InkWell(
      onTap: () {
        FirebaseFirestore.instance
            .collection('users')
            .doc(uid)
            .update({'currentMood': mood});
        Navigator.pop(context);
      },
      child: Column(
        children: [
          CircleAvatar(
              radius: 28,
              backgroundColor: color.withOpacity(0.1),
              child: Icon(icon, color: color, size: 28)),
          const SizedBox(height: 5),
          Text(mood,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold))
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final User? user = FirebaseAuth.instance.currentUser;
    if (user == null) return const Center(child: Text("Login Required"));

    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .snapshots(),
      builder: (context, userSnap) {
        if (!userSnap.hasData)
          return const Center(child: CircularProgressIndicator());

        var userData = userSnap.data!.data() as Map<String, dynamic>;
        String code = userData['familyCode'] ?? '---';
        String nickname = userData['nickname'] ?? 'Me'; // 🔥 Custom Name විතරයි
        String myMood = userData['currentMood'] ?? 'Happy';
        String? photoUrl = userData['photoUrl'];

        return Scaffold(
          backgroundColor: const Color(0xFFF5F7FA),
          body: SingleChildScrollView(
            child: Column(
              children: [
                // Header
                Container(
                  padding: const EdgeInsets.fromLTRB(25, 60, 20, 40),
                  decoration: const BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.only(
                        bottomLeft: Radius.circular(30),
                        bottomRight: Radius.circular(30)),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text("AuraX Protect",
                              style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 24,
                                  fontWeight: FontWeight.bold)),
                          const SizedBox(height: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.2),
                                borderRadius: BorderRadius.circular(12)),
                            child: Row(
                              children: [
                                const Icon(Icons.vpn_key,
                                    color: Colors.white, size: 16),
                                const SizedBox(width: 8),
                                Text("Code: $code",
                                    style: const TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 16,
                                        letterSpacing: 1)),
                              ],
                            ),
                          ),
                        ],
                      ),
                      Row(
                        children: [
                          _headerBtn(Icons.edit, () {}),
                          const SizedBox(width: 10),
                          _headerBtn(Icons.logout,
                              () => FirebaseAuth.instance.signOut()),
                        ],
                      )
                    ],
                  ),
                ),

                Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      // Step Champion
                      Container(
                        padding: const EdgeInsets.all(15),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(colors: [
                            Colors.green.shade700,
                            AppColors.primary
                          ]),
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: [
                            BoxShadow(
                                color: AppColors.primary.withOpacity(0.4),
                                blurRadius: 10,
                                offset: const Offset(0, 5))
                          ],
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.emoji_events,
                                color: Colors.yellowAccent, size: 40),
                            const SizedBox(width: 15),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: const [
                                Text("Step Champion 🏆",
                                    style: TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 16)),
                                Text("Calculating...",
                                    style: TextStyle(
                                        color: Colors.white70, fontSize: 14)),
                              ],
                            )
                          ],
                        ),
                      ),

                      const SizedBox(height: 25),

                      // 🔥 My Status Card (CLEAN NAME ONLY)
                      GestureDetector(
                        onTap: () => _showMoodSelector(context, user.uid),
                        child: Container(
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(25),
                              boxShadow: [
                                BoxShadow(
                                    color: Colors.grey.withOpacity(0.08),
                                    blurRadius: 20)
                              ],
                              border: Border.all(
                                  color: _getMoodColor(myMood).withOpacity(0.5),
                                  width: 1.5)),
                          child: Column(
                            children: [
                              Row(
                                children: [
                                  // Profile Pic
                                  Stack(
                                    children: [
                                      _buildProfileImage(
                                          photoUrl, nickname, 30),
                                      Positioned(
                                          bottom: 0,
                                          right: 0,
                                          child: Container(
                                              padding: const EdgeInsets.all(4),
                                              decoration: const BoxDecoration(
                                                  color: Colors.white,
                                                  shape: BoxShape.circle),
                                              child: const Icon(Icons.edit,
                                                  size: 14,
                                                  color: Colors.grey)))
                                    ],
                                  ),
                                  const SizedBox(width: 15),

                                  // 🔥 FIXED: නම විතරයි (No (Child/Parent) garbage)
                                  Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(nickname,
                                          style: const TextStyle(
                                              fontSize: 20,
                                              fontWeight: FontWeight.bold,
                                              color: Colors.black87)),
                                      Text("Mood: $myMood",
                                          style: TextStyle(
                                              color: _getMoodColor(myMood),
                                              fontWeight: FontWeight.bold,
                                              fontSize: 13)),
                                    ],
                                  ),
                                ],
                              ),
                              const SizedBox(height: 20),
                              const Divider(height: 1),
                              const SizedBox(height: 15),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceAround,
                                children: [
                                  _statusItem(
                                      Icons.battery_charging_full,
                                      "${userData['batteryLevel'] ?? 100}%",
                                      "Battery",
                                      Colors.green),
                                  _statusItem(
                                      Icons.directions_walk,
                                      "${userData['steps'] ?? 0}",
                                      "Steps",
                                      AppColors.primary),
                                  _statusItem(Icons.local_fire_department,
                                      "Active", "Status", Colors.orange),
                                ],
                              )
                            ],
                          ),
                        ),
                      ),

                      const SizedBox(height: 25),
                      Align(
                          alignment: Alignment.centerLeft,
                          child: Text("Family Members",
                              style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.textDark))),
                      const SizedBox(height: 15),

                      // Family List
                      StreamBuilder<QuerySnapshot>(
                        stream: FirebaseFirestore.instance
                            .collection('users')
                            .where('familyCode', isEqualTo: code)
                            .snapshots(),
                        builder: (context, snap) {
                          if (!snap.hasData)
                            return const Center(
                                child: CircularProgressIndicator());
                          var list = snap.data!.docs
                              .where((d) => d.id != user.uid)
                              .toList();

                          if (list.isEmpty) {
                            return const Center(
                                child: Text("No family members yet.",
                                    style: TextStyle(color: Colors.grey)));
                          }

                          return ListView.builder(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: list.length,
                            itemBuilder: (ctx, i) {
                              var d = list[i].data() as Map<String, dynamic>;
                              String mood = d['currentMood'] ?? 'Happy';
                              String dist = _calculateDistance(
                                  userData['latitude'],
                                  userData['longitude'],
                                  d['latitude'],
                                  d['longitude']);

                              return Container(
                                margin: const EdgeInsets.only(bottom: 15),
                                padding: const EdgeInsets.all(15),
                                decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(20),
                                    boxShadow: [
                                      BoxShadow(
                                          color: Colors.grey.withOpacity(0.05),
                                          blurRadius: 10)
                                    ]),
                                child: Row(
                                  children: [
                                    // 🔥 Member Pic (Google or Initial)
                                    _buildProfileImage(d['photoUrl'],
                                        d['nickname'] ?? 'U', 24),
                                    const SizedBox(width: 15),
                                    Expanded(
                                      child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            // 🔥 FIXED: නම විතරයි
                                            Text(d['nickname'] ?? 'Unknown',
                                                style: const TextStyle(
                                                    fontWeight: FontWeight.bold,
                                                    fontSize: 16)),
                                            const SizedBox(height: 4),
                                            Row(children: [
                                              Icon(Icons.location_on,
                                                  size: 12, color: Colors.grey),
                                              const SizedBox(width: 4),
                                              Text("$dist away • $mood",
                                                  style: const TextStyle(
                                                      color: Colors.grey,
                                                      fontSize: 12)),
                                            ])
                                          ]),
                                    ),
                                    Row(children: [
                                      Icon(Icons.battery_std,
                                          size: 18, color: Colors.green),
                                      Text("${d['batteryLevel']}%",
                                          style: const TextStyle(
                                              fontSize: 13,
                                              fontWeight: FontWeight.bold))
                                    ]),
                                  ],
                                ),
                              );
                            },
                          );
                        },
                      )
                    ],
                  ),
                )
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _headerBtn(IconData icon, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.2), shape: BoxShape.circle),
        child: Icon(icon, color: Colors.white, size: 22),
      ),
    );
  }

  Widget _statusItem(IconData icon, String val, String label, Color col) {
    return Column(children: [
      Icon(icon, color: col, size: 26),
      const SizedBox(height: 4),
      Text(val,
          style:
              TextStyle(fontWeight: FontWeight.bold, color: col, fontSize: 15)),
      Text(label, style: const TextStyle(color: Colors.grey, fontSize: 11)),
    ]);
  }
}
