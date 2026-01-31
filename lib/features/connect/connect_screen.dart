import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:animate_do/animate_do.dart';
import 'chat_screen.dart'; // ඊළඟට හදන ෆයිල් එක

class ConnectScreen extends StatelessWidget {
  const ConnectScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final User? user = FirebaseAuth.instance.currentUser;

    return Scaffold(
      backgroundColor: const Color(0xFFF0F4F4),
      appBar: AppBar(
        title: Text("Family Connect",
            style: GoogleFonts.poppins(
                fontWeight: FontWeight.bold, color: Colors.white)),
        backgroundColor: const Color(0xFF004D40),
        elevation: 0,
        centerTitle: true,
      ),
      body: StreamBuilder<DocumentSnapshot>(
        stream: FirebaseFirestore.instance
            .collection('users')
            .doc(user?.uid)
            .snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData)
            return const Center(child: CircularProgressIndicator());

          var myData = snapshot.data!.data() as Map<String, dynamic>;
          String familyCode = myData['familyCode'];

          return StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance
                .collection('users')
                .where('familyCode', isEqualTo: familyCode)
                .snapshots(),
            builder: (context, familySnap) {
              if (!familySnap.hasData)
                return const Center(child: CircularProgressIndicator());

              // මාව ලිස්ට් එකෙන් අයින් කරනවා (Filter out myself)
              var members = familySnap.data!.docs
                  .where((m) => m['uid'] != user!.uid)
                  .toList();

              if (members.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.people_outline,
                          size: 80, color: Colors.grey),
                      Text("No family members yet!",
                          style: GoogleFonts.poppins(color: Colors.grey)),
                    ],
                  ),
                );
              }

              return ListView.builder(
                padding: const EdgeInsets.all(15),
                itemCount: members.length,
                itemBuilder: (context, index) {
                  var m = members[index].data() as Map<String, dynamic>;
                  String name = m['nickname'] ?? "Unknown";
                  String photo = m['photoUrl'] ?? "";
                  String uid = m['uid'];
                  bool isOnline = false; // පස්සේ හදමු

                  return FadeInUp(
                    delay: Duration(milliseconds: index * 100),
                    child: Card(
                      elevation: 3,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(15)),
                      margin: const EdgeInsets.only(bottom: 15),
                      child: ListTile(
                        contentPadding: const EdgeInsets.all(10),
                        leading: Stack(
                          children: [
                            CircleAvatar(
                              radius: 28,
                              backgroundImage:
                                  photo.isNotEmpty ? NetworkImage(photo) : null,
                              backgroundColor: Colors.teal.shade100,
                              child: photo.isEmpty
                                  ? Text(name[0],
                                      style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 20,
                                          color: Colors.teal))
                                  : null,
                            ),
                            // Online Dot (Fake for design, real logic later)
                            Positioned(
                                right: 0,
                                bottom: 0,
                                child: Container(
                                    width: 12,
                                    height: 12,
                                    decoration: BoxDecoration(
                                        color: Colors.green,
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                            color: Colors.white, width: 2)))),
                          ],
                        ),
                        title: Text(name,
                            style: GoogleFonts.poppins(
                                fontWeight: FontWeight.bold, fontSize: 16)),
                        subtitle: Text("Tap to chat",
                            style: GoogleFonts.poppins(
                                fontSize: 12, color: Colors.grey)),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                                icon:
                                    const Icon(Icons.call, color: Colors.green),
                                onPressed: () {}), // Call
                            IconButton(
                                icon: const Icon(Icons.videocam,
                                    color: Colors.blue),
                                onPressed: () {}), // Video
                          ],
                        ),
                        onTap: () {
                          // චැට් එකට යනවා
                          Navigator.push(
                              context,
                              MaterialPageRoute(
                                  builder: (_) => ChatScreen(
                                      peerId: uid,
                                      peerName: name,
                                      peerAvatar: photo)));
                        },
                      ),
                    ),
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}
