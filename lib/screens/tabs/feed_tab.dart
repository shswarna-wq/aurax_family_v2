import 'dart:io';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart'; // Storage
import 'package:image_picker/image_picker.dart'; // Gallery
import 'package:timeago/timeago.dart' as timeago;
import 'package:cached_network_image/cached_network_image.dart'; // Fast Image Load
import '../../core/app_colors.dart';

class FeedTab extends StatefulWidget {
  const FeedTab({super.key});

  @override
  State<FeedTab> createState() => _FeedTabState();
}

class _FeedTabState extends State<FeedTab> {
  final TextEditingController _postController = TextEditingController();
  final TextEditingController _commentController = TextEditingController();
  bool _isPosting = false;
  File? _selectedPostImage; // තෝරාගත් පින්තූරය

  final List<Map<String, dynamic>> _quickStatus = [
    {'label': 'Eating', 'icon': Icons.restaurant, 'color': Colors.orange},
    {'label': 'Traveling', 'icon': Icons.directions_bus, 'color': Colors.blue},
    {'label': 'Safe', 'icon': Icons.verified_user, 'color': Colors.green},
    {'label': 'Sleeping', 'icon': Icons.bed, 'color': Colors.indigo},
    {
      'label': 'Happy',
      'icon': Icons.sentiment_very_satisfied,
      'color': Colors.amber
    },
  ];

  final List<String> _smartReplies = [
    "Great! ❤️",
    "Call me 📞",
    "Take care 💊",
    "Miss you 🥺",
    "Ok 👍"
  ];

  // 🔥 1. පින්තූරයක් තෝරාගැනීම (Gallery)
  Future<void> _pickImage(bool isProfile) async {
    try {
      final ImagePicker picker = ImagePicker();
      final XFile? image = await picker.pickImage(
          source: ImageSource.gallery,
          imageQuality: 70); // Quality increased slightly for better feed view

      if (image != null) {
        if (isProfile) {
          _uploadProfilePhoto(File(image.path));
        } else {
          setState(() => _selectedPostImage = File(image.path));
        }
      }
    } catch (e) {
      print("Image Picker Error: $e");
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text("Allow gallery permission in settings.")));
    }
  }

  // 🔥 2. Profile Photo Upload
  Future<void> _uploadProfilePhoto(File file) async {
    try {
      String uid = FirebaseAuth.instance.currentUser!.uid;
      Reference ref =
          FirebaseStorage.instance.ref().child('profile_pics/$uid.jpg');
      await ref.putFile(file);
      String downloadUrl = await ref.getDownloadURL();
      await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .update({'photoUrl': downloadUrl});
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Profile photo updated!")));
    } catch (e) {
      print("Upload Error: $e");
    }
  }

  // 🔥 3. Post එක යැවීම
  void _sendPost(String text, String type,
      {IconData? icon, Color? color}) async {
    if (text.trim().isEmpty && _selectedPostImage == null) return;

    setState(() => _isPosting = true);
    User? user = FirebaseAuth.instance.currentUser;

    try {
      DocumentSnapshot userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user!.uid)
          .get();
      if (!userDoc.exists) return;

      String familyCode = userDoc.get('familyCode') ?? '';
      if (familyCode.isEmpty) return;

      String nickname = userDoc.get('nickname') ?? 'Unknown';
      String? userPhoto = (userDoc.data() as Map).containsKey('photoUrl')
          ? userDoc.get('photoUrl')
          : null;
      String? postImageUrl;

      if (_selectedPostImage != null) {
        String fileName = DateTime.now().millisecondsSinceEpoch.toString();
        Reference ref = FirebaseStorage.instance
            .ref()
            .child('post_images/$familyCode/$fileName.jpg');
        await ref.putFile(_selectedPostImage!);
        postImageUrl = await ref.getDownloadURL();
      }

      await FirebaseFirestore.instance.collection('posts').add({
        'familyCode': familyCode,
        'uid': user.uid,
        'authorName': nickname,
        'authorPhoto': userPhoto,
        'text': text,
        'postImageUrl': postImageUrl,
        'type': type,
        'statusIcon': icon?.codePoint,
        'statusColor': color?.value,
        'timestamp': FieldValue.serverTimestamp(),
        'likes': [],
      });

      _postController.clear();
      setState(() => _selectedPostImage = null);
      FocusScope.of(context).unfocus();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Failed to post. Check internet.")));
    }
    if (mounted) setState(() => _isPosting = false);
  }

  // 🔥 4. DELETE POST FUNCTION
  void _deletePost(String docId, String? imageUrl) async {
    try {
      // 1. Storage එකේ ෆොටෝ එකක් තිබුණොත් ඒක මකනවා
      if (imageUrl != null) {
        await FirebaseStorage.instance.refFromURL(imageUrl).delete();
      }
      // 2. Database එකෙන් Post එක මකනවා
      await FirebaseFirestore.instance.collection('posts').doc(docId).delete();

      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Post deleted successfully.")));
    } catch (e) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text("Error deleting post.")));
    }
  }

  // 🔥 5. EDIT POST FUNCTION
  void _editPost(String docId, String currentText) {
    TextEditingController editController =
        TextEditingController(text: currentText);

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Edit Post"),
        content: TextField(
          controller: editController,
          maxLines: 3,
          decoration: const InputDecoration(
              border: OutlineInputBorder(), hintText: "Update your text..."),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("Cancel")),
          ElevatedButton(
            onPressed: () async {
              if (editController.text.trim().isNotEmpty) {
                await FirebaseFirestore.instance
                    .collection('posts')
                    .doc(docId)
                    .update({'text': editController.text.trim()});
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text("Post updated!")));
              }
            },
            child: const Text("Save"),
          ),
        ],
      ),
    );
  }

  Widget _buildProfileImage(String? url, String name, double radius) {
    if (url != null && url.isNotEmpty) {
      return CircleAvatar(
          radius: radius,
          backgroundImage: CachedNetworkImageProvider(url),
          backgroundColor: Colors.grey.shade200);
    }
    return CircleAvatar(
        radius: radius,
        backgroundColor: AppColors.primary.withOpacity(0.2),
        child: Text(name.isNotEmpty ? name[0].toUpperCase() : 'U',
            style: TextStyle(
                fontSize: radius,
                fontWeight: FontWeight.bold,
                color: AppColors.primary)));
  }

  void _toggleLike(String docId, List likes) {
    String uid = FirebaseAuth.instance.currentUser!.uid;
    if (likes.contains(uid)) {
      FirebaseFirestore.instance.collection('posts').doc(docId).update({
        'likes': FieldValue.arrayRemove([uid])
      });
    } else {
      FirebaseFirestore.instance.collection('posts').doc(docId).update({
        'likes': FieldValue.arrayUnion([uid])
      });
    }
  }

  void _sendComment(String postId, String text) async {
    if (text.trim().isEmpty) return;
    User? user = FirebaseAuth.instance.currentUser;
    DocumentSnapshot userDoc = await FirebaseFirestore.instance
        .collection('users')
        .doc(user!.uid)
        .get();
    String nickname = userDoc.get('nickname') ?? 'User';
    String? photoUrl = (userDoc.data() as Map).containsKey('photoUrl')
        ? userDoc.get('photoUrl')
        : null;

    await FirebaseFirestore.instance
        .collection('posts')
        .doc(postId)
        .collection('comments')
        .add({
      'text': text,
      'uid': user.uid,
      'authorName': nickname,
      'authorPhoto': photoUrl,
      'timestamp': FieldValue.serverTimestamp(),
    });
    _commentController.clear();
  }

  void _showCommentSheet(BuildContext context, String postId) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Container(
          height: MediaQuery.of(context).size.height * 0.75,
          decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
          child: Column(
            children: [
              Container(
                  margin: const EdgeInsets.only(top: 10),
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                      color: Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(2))),
              const Padding(
                  padding: EdgeInsets.all(15),
                  child: Text("Comments",
                      style: TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 16))),
              const Divider(height: 1),
              Expanded(
                child: StreamBuilder<QuerySnapshot>(
                  stream: FirebaseFirestore.instance
                      .collection('posts')
                      .doc(postId)
                      .collection('comments')
                      .orderBy('timestamp', descending: false)
                      .snapshots(),
                  builder: (context, snapshot) {
                    if (!snapshot.hasData)
                      return const Center(child: CircularProgressIndicator());
                    var comments = snapshot.data!.docs;
                    if (comments.isEmpty)
                      return const Center(
                          child: Text("No comments yet.",
                              style: TextStyle(color: Colors.grey)));
                    return ListView.builder(
                      padding: const EdgeInsets.all(15),
                      itemCount: comments.length,
                      itemBuilder: (context, index) {
                        var c = comments[index].data() as Map<String, dynamic>;
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 15),
                          child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _buildProfileImage(c['authorPhoto'],
                                    c['authorName'] ?? 'U', 18),
                                const SizedBox(width: 10),
                                Expanded(
                                    child: Container(
                                        padding: const EdgeInsets.all(12),
                                        decoration: BoxDecoration(
                                            color: Colors.grey.shade100,
                                            borderRadius:
                                                BorderRadius.circular(15)),
                                        child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(c['authorName'] ?? 'Unknown',
                                                  style: const TextStyle(
                                                      fontWeight:
                                                          FontWeight.bold,
                                                      fontSize: 13)),
                                              const SizedBox(height: 3),
                                              Text(c['text'],
                                                  style: const TextStyle(
                                                      fontSize: 14))
                                            ])))
                              ]),
                        );
                      },
                    );
                  },
                ),
              ),
              Container(
                padding: EdgeInsets.fromLTRB(
                    10, 10, 10, MediaQuery.of(context).viewInsets.bottom + 10),
                decoration: BoxDecoration(color: Colors.white, boxShadow: [
                  BoxShadow(
                      color: Colors.black12,
                      blurRadius: 5,
                      offset: Offset(0, -2))
                ]),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  SizedBox(
                      height: 35,
                      child: ListView.builder(
                          scrollDirection: Axis.horizontal,
                          itemCount: _smartReplies.length,
                          itemBuilder: (context, index) {
                            return Padding(
                                padding: const EdgeInsets.only(right: 8),
                                child: ActionChip(
                                    label: Text(_smartReplies[index],
                                        style: const TextStyle(fontSize: 11)),
                                    backgroundColor: Colors.grey.shade100,
                                    onPressed: () => _sendComment(
                                        postId, _smartReplies[index])));
                          })),
                  const SizedBox(height: 10),
                  Row(children: [
                    Expanded(
                        child: TextField(
                            controller: _commentController,
                            decoration: InputDecoration(
                                hintText: "Write a comment...",
                                filled: true,
                                fillColor: Colors.grey.shade100,
                                contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 15, vertical: 10),
                                border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(25),
                                    borderSide: BorderSide.none)))),
                    IconButton(
                        icon: const Icon(Icons.send, color: AppColors.primary),
                        onPressed: () =>
                            _sendComment(postId, _commentController.text))
                  ]),
                ]),
              )
            ],
          ),
        );
      },
    );
  }

  // 🔥 6. FULL SCREEN IMAGE VIEWER (Facebook Style)
  void _openFullScreenImage(String imageUrl) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) {
      return Scaffold(
        backgroundColor: Colors.black,
        appBar: AppBar(
          backgroundColor: Colors.black,
          iconTheme: const IconThemeData(color: Colors.white),
        ),
        body: Center(
          child: InteractiveViewer(
            panEnabled: true,
            minScale: 0.5,
            maxScale: 4,
            child: CachedNetworkImage(
              imageUrl: imageUrl,
              fit: BoxFit.contain,
              placeholder: (context, url) =>
                  const CircularProgressIndicator(color: Colors.white),
              errorWidget: (context, url, error) =>
                  const Icon(Icons.broken_image, color: Colors.white, size: 50),
            ),
          ),
        ),
      );
    }));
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
        String familyCode = userData['familyCode'] ?? '';
        String nickname = userData['nickname'] ?? 'Me';
        String? photoUrl = userData['photoUrl'];

        if (familyCode.isEmpty)
          return const Center(child: Text("No Family Code found."));

        return Scaffold(
          backgroundColor: const Color(0xFFF0F2F5),
          body: Column(
            children: [
              Container(
                padding: const EdgeInsets.fromLTRB(20, 50, 20, 20),
                decoration: const BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.only(
                        bottomLeft: Radius.circular(20),
                        bottomRight: Radius.circular(20))),
                child: Row(children: const [
                  Icon(Icons.diversity_1, color: Colors.white),
                  SizedBox(width: 10),
                  Text("Family Feed",
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 22,
                          fontWeight: FontWeight.bold))
                ]),
              ),
              Container(
                color: Colors.white,
                padding: const EdgeInsets.all(15),
                child: Column(
                  children: [
                    Row(
                      children: [
                        GestureDetector(
                          onTap: () => _pickImage(true),
                          child: Stack(children: [
                            _buildProfileImage(photoUrl, nickname, 22),
                            Positioned(
                                bottom: 0,
                                right: 0,
                                child: Container(
                                    padding: const EdgeInsets.all(2),
                                    decoration: const BoxDecoration(
                                        color: Colors.white,
                                        shape: BoxShape.circle),
                                    child: const Icon(Icons.camera_alt,
                                        size: 12, color: Colors.black54)))
                          ]),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                            child: TextField(
                                controller: _postController,
                                decoration: const InputDecoration(
                                    hintText: "Share update...",
                                    border: InputBorder.none))),
                        IconButton(
                            icon: const Icon(Icons.image, color: Colors.green),
                            onPressed: () => _pickImage(false)),
                        IconButton(
                            icon: _isPosting
                                ? const SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                        strokeWidth: 2))
                                : const Icon(Icons.send,
                                    color: AppColors.primary),
                            onPressed: () =>
                                _sendPost(_postController.text, 'normal'))
                      ],
                    ),
                    if (_selectedPostImage != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 10, bottom: 10),
                        child: Stack(children: [
                          ClipRRect(
                              borderRadius: BorderRadius.circular(10),
                              child: Image.file(_selectedPostImage!,
                                  height: 250, // Preview එකට විතරක්
                                  width: double.infinity,
                                  fit: BoxFit.cover)),
                          Positioned(
                              top: 5,
                              right: 5,
                              child: GestureDetector(
                                  onTap: () =>
                                      setState(() => _selectedPostImage = null),
                                  child: Container(
                                      padding: const EdgeInsets.all(5),
                                      decoration: const BoxDecoration(
                                          color: Colors.black54,
                                          shape: BoxShape.circle),
                                      child: const Icon(Icons.close,
                                          color: Colors.white, size: 15))))
                        ]),
                      ),
                    const Divider(),
                    SizedBox(
                        height: 40,
                        child: ListView.builder(
                            scrollDirection: Axis.horizontal,
                            itemCount: _quickStatus.length,
                            itemBuilder: (context, index) {
                              var status = _quickStatus[index];
                              return Padding(
                                  padding: const EdgeInsets.only(right: 8.0),
                                  child: ActionChip(
                                      avatar: Icon(status['icon'],
                                          size: 16, color: Colors.white),
                                      label: Text(status['label'],
                                          style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 12)),
                                      backgroundColor: status['color'],
                                      onPressed: () => _sendPost(
                                          "Status: ${status['label']}",
                                          'status',
                                          icon: status['icon'],
                                          color: status['color'])));
                            })),
                  ],
                ),
              ),
              Expanded(
                child: StreamBuilder<QuerySnapshot>(
                  stream: FirebaseFirestore.instance
                      .collection('posts')
                      .where('familyCode', isEqualTo: familyCode)
                      .orderBy('timestamp', descending: true)
                      .snapshots(),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting)
                      return const Center(child: CircularProgressIndicator());
                    if (!snapshot.hasData || snapshot.data!.docs.isEmpty)
                      return const Center(
                          child: Text("No posts yet.",
                              style: TextStyle(color: Colors.grey)));
                    var posts = snapshot.data!.docs;

                    return ListView.builder(
                      padding: const EdgeInsets.all(10),
                      itemCount: posts.length,
                      itemBuilder: (context, index) {
                        var post = posts[index].data() as Map<String, dynamic>;
                        return _buildPostCard(post, posts[index].id, user.uid);
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildPostCard(Map<String, dynamic> post, String docId, String myUid) {
    bool isStatus = post['type'] == 'status';
    List likes = post['likes'] ?? [];
    bool isLiked = likes.contains(myUid);
    Timestamp? timestamp = post['timestamp'] as Timestamp?;
    String? postImageUrl = post['postImageUrl'];
    bool isMyPost = post['uid'] == myUid;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(15),
          boxShadow: [
            BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 5)
          ]),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                _buildProfileImage(
                    post['authorPhoto'], post['authorName'] ?? 'U', 18),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(post['authorName'] ?? 'Unknown',
                            style:
                                const TextStyle(fontWeight: FontWeight.bold)),
                        Text(
                            timestamp != null
                                ? timeago.format(timestamp.toDate())
                                : 'Just now',
                            style: const TextStyle(
                                color: Colors.grey, fontSize: 10)),
                      ]),
                ),
                if (isMyPost)
                  PopupMenuButton<String>(
                    onSelected: (value) {
                      if (value == 'edit') {
                        if (!isStatus) _editPost(docId, post['text']);
                      } else if (value == 'delete') {
                        _deletePost(docId, postImageUrl);
                      }
                    },
                    itemBuilder: (BuildContext context) =>
                        <PopupMenuEntry<String>>[
                      if (!isStatus)
                        const PopupMenuItem<String>(
                            value: 'edit',
                            child: Row(children: [
                              Icon(Icons.edit, color: Colors.blue),
                              SizedBox(width: 10),
                              Text('Edit')
                            ])),
                      const PopupMenuItem<String>(
                          value: 'delete',
                          child: Row(children: [
                            Icon(Icons.delete, color: Colors.red),
                            SizedBox(width: 10),
                            Text('Delete')
                          ])),
                    ],
                    icon: const Icon(Icons.more_vert, color: Colors.grey),
                  ),
              ],
            ),
          ),

          // Content (Text/Status)
          if (isStatus)
            Container(
                width: double.infinity,
                padding:
                    const EdgeInsets.symmetric(vertical: 20, horizontal: 15),
                decoration: BoxDecoration(
                    gradient: LinearGradient(colors: [
                  Color(post['statusColor']).withOpacity(0.8),
                  Color(post['statusColor'])
                ])),
                child: Column(children: [
                  Icon(
                      IconData(post['statusIcon'], fontFamily: 'MaterialIcons'),
                      color: Colors.white,
                      size: 40),
                  const SizedBox(height: 10),
                  Text(post['text'].toString().replaceAll("Status: ", ""),
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.bold))
                ]))
          else if (post['text'] != null && post['text'].toString().isNotEmpty)
            Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 15, vertical: 5),
                child: Text(post['text'],
                    style:
                        const TextStyle(fontSize: 15, color: Colors.black87))),

          // 🔥 UPDATED IMAGE PREVIEW LOGIC (Facebook Style)
          if (postImageUrl != null)
            GestureDetector(
              onTap: () => _openFullScreenImage(postImageUrl),
              child: Container(
                margin: const EdgeInsets.only(top: 8),
                constraints: const BoxConstraints(
                  maxHeight: 500, // Maximum height to prevent super long posts
                ),
                width: double.infinity,
                child: CachedNetworkImage(
                  imageUrl: postImageUrl,
                  fit: BoxFit.cover, // Ensures image fills the width properly
                  memCacheWidth: 1080, // Optimized for performance (2GB RAM)
                  placeholder: (context, url) => Container(
                    height: 250,
                    color: Colors.grey.shade200,
                    child: const Center(child: CircularProgressIndicator()),
                  ),
                  errorWidget: (context, url, error) => Container(
                    height: 200,
                    color: Colors.grey.shade200,
                    child: const Icon(Icons.broken_image, color: Colors.grey),
                  ),
                ),
              ),
            ),

          const Divider(),
          // Footer Buttons
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                TextButton.icon(
                    onPressed: () => _toggleLike(docId, likes),
                    icon: Icon(isLiked ? Icons.favorite : Icons.favorite_border,
                        color: isLiked ? Colors.red : Colors.grey),
                    label: Text(likes.isNotEmpty ? "${likes.length}" : "Like",
                        style: TextStyle(
                            color: isLiked ? Colors.red : Colors.grey))),
                TextButton.icon(
                    onPressed: () => _showCommentSheet(context, docId),
                    icon: const Icon(Icons.mode_comment_outlined,
                        color: Colors.grey),
                    label: const Text("Comment",
                        style: TextStyle(color: Colors.grey))),
              ],
            ),
          )
        ],
      ),
    );
  }
}
