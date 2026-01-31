import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart'; // LatLng වලට
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_fonts/google_fonts.dart';

class MapScreen extends StatefulWidget {
  const MapScreen({super.key});

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  final MapController _mapController = MapController();
  final User? user = FirebaseAuth.instance.currentUser;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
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

          // Get All Family Members
          return StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance
                .collection('users')
                .where('familyCode', isEqualTo: familyCode)
                .snapshots(),
            builder: (context, familySnapshot) {
              if (!familySnapshot.hasData)
                return const Center(child: CircularProgressIndicator());

              List<Marker> markers = [];
              LatLng centerPoint =
                  const LatLng(6.9271, 79.8612); // Default Colombo

              for (var doc in familySnapshot.data!.docs) {
                var data = doc.data() as Map<String, dynamic>;
                if (data['latitude'] != null && data['longitude'] != null) {
                  LatLng pos = LatLng(data['latitude'], data['longitude']);
                  if (data['uid'] == user!.uid)
                    centerPoint = pos; // Center map on me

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
                              radius: 15,
                              backgroundImage: data['photoUrl'] != null
                                  ? NetworkImage(data['photoUrl'])
                                  : null,
                              child: data['photoUrl'] == null
                                  ? const Icon(Icons.person, size: 15)
                                  : null,
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 5, vertical: 2),
                            decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(5)),
                            child: Text(data['nickname'] ?? "Member",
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
                options:
                    MapOptions(initialCenter: centerPoint, initialZoom: 15.0),
                children: [
                  TileLayer(
                      urlTemplate:
                          'https://tile.openstreetmap.org/{z}/{x}/{y}.png'),
                  MarkerLayer(markers: markers),
                  // History Lines (Polylines) can be added here similarly
                ],
              );
            },
          );
        },
      ),
    );
  }
}
