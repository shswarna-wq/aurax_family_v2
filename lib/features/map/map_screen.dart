import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class MapScreen extends StatefulWidget {
  // 🔥 අලුත් වෙනස්කම: මැප් එකට එනකොටම පෙන්නන්න ඕන තැන (Optional)
  final double? initialLat;
  final double? initialLng;

  const MapScreen({super.key, this.initialLat, this.initialLng});

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  final MapController _mapController = MapController();
  final User? user = FirebaseAuth.instance.currentUser;

  @override
  Widget build(BuildContext context) {
    // ඩීෆෝල්ට් ලොකේෂන් එක (Colombo) හෝ පාස් කරපු ලොකේෂන් එක
    LatLng centerPoint =
        (widget.initialLat != null && widget.initialLng != null)
            ? LatLng(widget.initialLat!, widget.initialLng!)
            : const LatLng(6.9271, 79.8612);

    return Scaffold(
      appBar: AppBar(
        title: const Text("Family Map"),
        backgroundColor: const Color(0xFF004D40),
        foregroundColor: Colors.white,
      ),
      body: StreamBuilder<DocumentSnapshot>(
        stream: FirebaseFirestore.instance
            .collection('users')
            .doc(user?.uid)
            .snapshots(),
        builder: (context, userSnapshot) {
          if (!userSnapshot.hasData)
            return const Center(child: CircularProgressIndicator());

          var userData = userSnapshot.data!.data() as Map<String, dynamic>;
          String familyCode = userData['familyCode'];

          return StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance
                .collection('users')
                .where('familyCode', isEqualTo: familyCode)
                .snapshots(),
            builder: (context, familySnapshot) {
              if (!familySnapshot.hasData)
                return const Center(child: CircularProgressIndicator());

              List<Marker> markers = [];

              for (var doc in familySnapshot.data!.docs) {
                var data = doc.data() as Map<String, dynamic>;
                if (data['latitude'] != null && data['longitude'] != null) {
                  LatLng pos = LatLng(data['latitude'], data['longitude']);

                  markers.add(
                    Marker(
                      point: pos,
                      width: 80,
                      height: 80,
                      child: Column(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(2),
                            decoration: BoxDecoration(
                                color: Colors.white,
                                shape: BoxShape.circle,
                                border:
                                    Border.all(color: Colors.teal, width: 2)),
                            child: CircleAvatar(
                              radius: 18,
                              backgroundImage: data['photoUrl'] != null
                                  ? NetworkImage(data['photoUrl'])
                                  : null,
                              child: data['photoUrl'] == null
                                  ? Text(data['nickname'][0])
                                  : null,
                            ),
                          ),
                          Container(
                            margin: const EdgeInsets.only(top: 2),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 5, vertical: 2),
                            decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(5),
                                boxShadow: [
                                  BoxShadow(
                                      blurRadius: 2, color: Colors.black26)
                                ]),
                            child: Text(data['nickname'] ?? "User",
                                style: const TextStyle(
                                    fontSize: 10, fontWeight: FontWeight.bold)),
                          )
                        ],
                      ),
                    ),
                  );
                }
              }

              return FlutterMap(
                mapController: _mapController,
                options: MapOptions(
                  initialCenter: centerPoint,
                  initialZoom: widget.initialLat != null
                      ? 16.0
                      : 12.0, // Focus කරලා ආවොත් Zoom කරනවා
                ),
                children: [
                  TileLayer(
                      urlTemplate:
                          'https://tile.openstreetmap.org/{z}/{x}/{y}.png'),
                  MarkerLayer(markers: markers),
                ],
              );
            },
          );
        },
      ),
    );
  }
}
