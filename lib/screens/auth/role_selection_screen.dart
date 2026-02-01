import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'dart:math';
import '../../core/app_colors.dart';

class RoleSelectionScreen extends StatefulWidget {
  const RoleSelectionScreen({super.key});

  @override
  State<RoleSelectionScreen> createState() => _RoleSelectionScreenState();
}

class _RoleSelectionScreenState extends State<RoleSelectionScreen> {
  String? _selectedCategory;
  String? _specificRole;
  final TextEditingController _nicknameController = TextEditingController();
  bool _isLoading = false;
  bool _isAdmin = false;

  final Map<String, List<String>> _roles = {
    'Parent': [
      'තාත්තා (Father)',
      'අම්මා (Mother)',
      'සීයා (Grandpa)',
      'ආච්චි (Grandma)'
    ],
    'Child': ['පුතා (Son)', 'දුව (Daughter)'],
  };

  @override
  void initState() {
    super.initState();
    _checkUserType();
  }

  void _checkUserType() {
    User? user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      setState(() {
        _isAdmin = !user.isAnonymous;
        _selectedCategory = _isAdmin ? 'Child' : 'Parent';
      });
    }
  }

  String _generateFamilyCode() {
    var rng = Random();
    return (100000 + rng.nextInt(900000)).toString();
  }

  void _saveAndContinue() async {
    if (_specificRole == null || _nicknameController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("කරුණාකර නම සහ භූමිකාව තෝරන්න.")));
      return;
    }

    setState(() => _isLoading = true);
    User? user = FirebaseAuth.instance.currentUser;

    if (user != null) {
      String familyCode = '';
      String? photoUrl = user.photoURL; // 🔥 Google Photo එක ගන්නවා

      if (_isAdmin) {
        DocumentSnapshot doc = await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .get();
        if (doc.exists &&
            (doc.data() as Map).containsKey('familyCode') &&
            doc.get('familyCode') != null &&
            doc.get('familyCode') != '') {
          familyCode = doc.get('familyCode');
        } else {
          familyCode = _generateFamilyCode();
        }
      } else {
        DocumentSnapshot doc = await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .get();
        familyCode = doc.get('familyCode');
      }

      await FirebaseFirestore.instance.collection('users').doc(user.uid).set({
        'uid': user.uid,
        'role': _selectedCategory,
        'specificRole': _specificRole,
        'nickname': _nicknameController.text.trim(), // 🔥 Custom Nickname Save
        'photoUrl': photoUrl, // 🔥 Photo URL Save
        'familyCode': familyCode,
        'isOnline': true,
        'latitude': 0.0,
        'longitude': 0.0,
        'batteryLevel': 100,
        'activity': 'Rest',
        'currentMood': 'Happy',
        'isAnonymous': !_isAdmin,
        'lastUpdate': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    }

    if (mounted) setState(() => _isLoading = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(25),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 20),
              Text("Profile Setup",
                  style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primary)),
              const SizedBox(height: 5),
              Text(
                  _isAdmin
                      ? "Admin (දරුවා) ලෙස ඇතුල් වේ."
                      : "සාමාජිකයෙක් (දෙමාපිය) ලෙස එක් වේ.",
                  style: const TextStyle(color: Colors.grey)),
              const SizedBox(height: 30),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: _isAdmin ? Colors.blue.shade50 : Colors.green.shade50,
                  borderRadius: BorderRadius.circular(15),
                  border:
                      Border.all(color: _isAdmin ? Colors.blue : Colors.green),
                ),
                child: Row(
                  children: [
                    Icon(
                        _isAdmin
                            ? Icons.admin_panel_settings
                            : Icons.family_restroom,
                        color: _isAdmin ? Colors.blue : Colors.green,
                        size: 30),
                    const SizedBox(width: 15),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(_isAdmin ? "Child (Admin)" : "Parent (Member)",
                            style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                                color: _isAdmin ? Colors.blue : Colors.green)),
                        Text(
                            _isAdmin
                                ? "පවුලේ කවය සාදන්නා"
                                : "පවුලට සම්බන්ධ වන්නා",
                            style: const TextStyle(
                                fontSize: 12, color: Colors.grey)),
                      ],
                    )
                  ],
                ),
              ),
              const SizedBox(height: 30),
              if (_selectedCategory != null) ...[
                Text(
                    "${_selectedCategory == 'Child' ? 'දරුවා' : 'වැඩිහිටි'} භූමිකාව:",
                    style: const TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: _roles[_selectedCategory]!.map((role) {
                    return ChoiceChip(
                      label: Text(role),
                      selected: _specificRole == role,
                      onSelected: (selected) =>
                          setState(() => _specificRole = role),
                      selectedColor: AppColors.primary,
                      labelStyle: TextStyle(
                          color: _specificRole == role
                              ? Colors.white
                              : Colors.black),
                    );
                  }).toList(),
                ),
              ],
              const SizedBox(height: 30),
              const Text("අන්වර්ථ නාමය (Nickname)",
                  style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 10),
              TextField(
                controller: _nicknameController,
                decoration: InputDecoration(
                    hintText: _isAdmin ? "Ex: Loku Putha" : "Ex: Amma",
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(15)),
                    filled: true,
                    fillColor: Colors.grey.shade50),
              ),
              const SizedBox(height: 40),
              SizedBox(
                width: double.infinity,
                height: 55,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _saveAndContinue,
                  style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(15))),
                  child: _isLoading
                      ? const CircularProgressIndicator(color: Colors.white)
                      : const Text("Confirm & Start",
                          style: TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
