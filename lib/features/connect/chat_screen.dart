import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class ChatScreen extends StatefulWidget {
  final String peerId;
  final String peerName;
  final String peerAvatar;

  const ChatScreen(
      {super.key,
      required this.peerId,
      required this.peerName,
      required this.peerAvatar});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final TextEditingController _msgController = TextEditingController();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF0F4F4),
      appBar: AppBar(
        backgroundColor: const Color(0xFF004D40),
        leading: IconButton(
            icon: const Icon(Icons.arrow_back, color: Colors.white),
            onPressed: () => Navigator.pop(context)),
        title: Row(
          children: [
            CircleAvatar(
                backgroundImage: widget.peerAvatar.isNotEmpty
                    ? NetworkImage(widget.peerAvatar)
                    : null,
                child: widget.peerAvatar.isEmpty
                    ? Text(widget.peerName[0])
                    : null),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(widget.peerName,
                    style: GoogleFonts.poppins(
                        fontSize: 16,
                        color: Colors.white,
                        fontWeight: FontWeight.bold)),
                Text("Online",
                    style: GoogleFonts.poppins(
                        fontSize: 10, color: Colors.greenAccent)),
              ],
            ),
          ],
        ),
        actions: [
          IconButton(
              icon: const Icon(Icons.call, color: Colors.white),
              onPressed: () {}),
          IconButton(
              icon: const Icon(Icons.videocam, color: Colors.white),
              onPressed: () {}),
        ],
      ),
      body: Column(
        children: [
          // Chat List (Placeholder for now)
          Expanded(
            child: Center(
              child: Text("Start chatting with ${widget.peerName}",
                  style: GoogleFonts.poppins(color: Colors.grey)),
            ),
          ),

          // Input Area (PhD Level Design)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
            color: Colors.white,
            child: Row(
              children: [
                IconButton(
                    icon: const Icon(Icons.add, color: Colors.teal),
                    onPressed: () {}), // Files
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 15),
                    decoration: BoxDecoration(
                        color: Colors.grey[100],
                        borderRadius: BorderRadius.circular(30)),
                    child: TextField(
                      controller: _msgController,
                      decoration: const InputDecoration(
                          hintText: "Type a message...",
                          border: InputBorder.none),
                    ),
                  ),
                ),
                IconButton(
                    icon: const Icon(Icons.mic, color: Colors.teal),
                    onPressed: () {}), // Voice Record
                const SizedBox(width: 5),
                CircleAvatar(
                  backgroundColor: const Color(0xFF004D40),
                  child: IconButton(
                      icon:
                          const Icon(Icons.send, color: Colors.white, size: 18),
                      onPressed: () {}),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
