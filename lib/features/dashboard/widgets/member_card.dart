import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:animate_do/animate_do.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'dart:math';
import '../../map/map_screen.dart';

class MemberCard extends StatelessWidget {
  final Map<String, dynamic> data;
  final bool isMe;

  const MemberCard({super.key, required this.data, required this.isMe});

  // Helper Functions
  double _getDistanceInKm(
      double? lat1, double? lon1, double? lat2, double? lon2) {
    if (lat1 == null || lon1 == null || lat2 == null || lon2 == null)
      return 0.0;
    var p = 0.017453292519943295;
    var a = 0.5 -
        cos((lat2 - lat1) * p) / 2 +
        cos(lat1 * p) * cos(lat2 * p) * (1 - cos((lon2 - lon1) * p)) / 2;
    return 12742 * asin(sqrt(a));
  }

  String _formatLastSeen(Timestamp? lastSeen) {
    if (lastSeen == null) return "Offline";
    Duration diff = DateTime.now().difference(lastSeen.toDate());
    if (diff.inMinutes < 1) return "Now";
    return "${diff.inMinutes}m ago";
  }

  @override
  Widget build(BuildContext context) {
    String name = isMe ? "Me" : (data['nickname'] ?? "Member");
    int battery = data['batteryLevel'] ?? 100;
    bool isCharging = data['isCharging'] ?? false;
    int steps = data['steps'] ?? 0;
    String status = data['status'] ?? "Active";
    Timestamp? lastSeen = data['lastLogin'];
    String address = data['address'] ?? "Locating...";
    String uid = data['uid'];

    double distKm = isMe
        ? 0.0
        : _getDistanceInKm(data['latitude'], data['longitude'], 0, 0);
    String distanceStr = isMe
        ? "Here"
        : (distKm < 1
            ? "${(distKm * 1000).toInt()} m"
            : "${distKm.toStringAsFixed(1)} km");
    bool isDanger = (data['isSOS'] ?? false);

    return GestureDetector(
      onLongPress: (!isMe)
          ? () {
              showDialog(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: const Text("Remove Member"),
                  content: Text("Remove $name?"),
                  actions: [
                    TextButton(
                        onPressed: () => Navigator.pop(ctx),
                        child: const Text("Cancel")),
                    ElevatedButton(
                        onPressed: () {
                          FirebaseFirestore.instance
                              .collection('users')
                              .doc(uid)
                              .update({'familyCode': null});
                          Navigator.pop(ctx);
                        },
                        child: const Text("Remove"))
                  ],
                ),
              );
            }
          : null,
      child: FadeInUp(
        child: Container(
          margin: const EdgeInsets.only(bottom: 15),
          decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: isDanger ? Border.all(color: Colors.red, width: 2) : null,
              boxShadow: [
                BoxShadow(
                    color: Colors.grey.withOpacity(0.1),
                    blurRadius: 15,
                    offset: const Offset(0, 5))
              ]),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(15),
                child: Row(children: [
                  Stack(children: [
                    CircleAvatar(
                        radius: 30,
                        backgroundImage: data['photoUrl'] != null
                            ? NetworkImage(data['photoUrl'])
                            : null,
                        child: data['photoUrl'] == null ? Text(name[0]) : null),
                    if (isCharging)
                      Positioned(
                          right: 0,
                          bottom: 0,
                          child: Icon(Icons.bolt,
                              color: Colors.amber[800], size: 22)),
                  ]),
                  const SizedBox(width: 15),
                  Expanded(
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                        Text(name,
                            style: GoogleFonts.poppins(
                                fontWeight: FontWeight.bold, fontSize: 18)),
                        Text(address,
                            style: GoogleFonts.poppins(
                                fontSize: 12, color: Colors.grey),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis),
                      ])),
                  IconButton(
                      icon: const Icon(Icons.map, color: Colors.blue),
                      onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (context) => const MapScreen()))),
                ]),
              ),
              const Divider(height: 1),
              Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _stat(Icons.battery_std, "$battery%", Colors.black,
                          "Battery"),
                      _stat(Icons.directions_walk, "$steps", Colors.teal,
                          "Steps"),
                      _stat(Icons.history, _formatLastSeen(lastSeen),
                          Colors.grey, "Seen"),
                      _stat(Icons.local_activity, status, Colors.purple,
                          "Status"),
                    ]),
              ),
              if (isDanger)
                Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(8),
                    color: Colors.red,
                    child: Text("SOS ALERT",
                        textAlign: TextAlign.center,
                        style: GoogleFonts.poppins(
                            color: Colors.white, fontWeight: FontWeight.bold)))
            ],
          ),
        ),
      ),
    );
  }

  Widget _stat(IconData icon, String value, Color color, String label) {
    return Column(children: [
      Icon(icon, size: 20, color: color),
      Text(value,
          style: GoogleFonts.poppins(
              fontSize: 12, fontWeight: FontWeight.bold, color: color)),
      Text(label, style: GoogleFonts.poppins(fontSize: 10, color: Colors.grey))
    ]);
  }
}
