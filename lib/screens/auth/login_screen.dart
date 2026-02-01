import 'package:flutter/material.dart';
import '../../core/app_colors.dart';
import '../../services/auth_service.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final AuthService _authService = AuthService();
  final TextEditingController _codeController = TextEditingController();
  bool _isLoading = false;

  // 1️⃣ Admin (Child) Login
  void _startNewFamily() async {
    setState(() => _isLoading = true);
    final user = await _authService.createFamilyWithGoogle();
    if (mounted) {
      setState(() => _isLoading = false);
      if (user == null) _showError("Google Login Failed");
    }
  }

  // 2️⃣ Parent (Member) Login
  void _connectToFamily() async {
    String code = _codeController.text.trim();
    if (code.length < 6) {
      _showError("කරුණාකර ඉලක්කම් 6 කේතය ඇතුළත් කරන්න.");
      return;
    }

    setState(() => _isLoading = true);
    final user = await _authService.joinWithCode(code);

    if (mounted) {
      setState(() => _isLoading = false);
      if (user == null) _showError("කේතය වැරදියි හෝ පවුල සොයාගත නොහැක.");
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
          content: Text(message),
          backgroundColor: Colors.redAccent,
          behavior: SnackBarBehavior.floating),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 30),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // 🔥 Emotion-based Branding
              const Icon(Icons.favorite_rounded,
                  size: 70, color: AppColors.primary),
              const SizedBox(height: 10),
              const Text("AuraX Family",
                  style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textDark)),
              const Text("ආදරයයි, රැකවරණයයි. එකම තැනක.",
                  style: TextStyle(color: Colors.grey, fontSize: 14)),

              const SizedBox(height: 50),

              // 🔥 Card 1: Start Family (For Children/Admin)
              _buildOptionCard(
                title: "මම පවුලක් ආරම්භ කරනවා",
                subtitle: "දරුවන් හෝ භාරකරුවන් සඳහා (Admin)",
                icon: Icons.add_home_work_rounded,
                color: Colors.blue.shade50,
                iconColor: Colors.blue,
                onTap: _startNewFamily,
                isLoading: _isLoading,
                isGoogle: true,
              ),

              const SizedBox(height: 20),

              const Row(children: [
                Expanded(child: Divider()),
                Padding(
                    padding: EdgeInsets.symmetric(horizontal: 10),
                    child: Text("OR", style: TextStyle(color: Colors.grey))),
                Expanded(child: Divider())
              ]),

              const SizedBox(height: 20),

              // 🔥 Card 2: Join Family (For Parents)
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.green.shade50,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Colors.green.withOpacity(0.3)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(children: [
                      Icon(Icons.link_rounded, color: Colors.green),
                      SizedBox(width: 10),
                      Text("දෙමාපියන් සම්බන්ධ කිරීම",
                          style: TextStyle(
                              fontWeight: FontWeight.bold, fontSize: 16)),
                    ]),
                    const SizedBox(height: 15),
                    TextField(
                      controller: _codeController,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        hintText: "Family Code (Ex: 123456)",
                        filled: true,
                        fillColor: Colors.white,
                        border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide.none),
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 15, vertical: 15),
                        suffixIcon: IconButton(
                          icon: _isLoading
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child:
                                      CircularProgressIndicator(strokeWidth: 2))
                              : const Icon(Icons.arrow_forward_rounded,
                                  color: Colors.green),
                          onPressed: _isLoading ? null : _connectToFamily,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const Spacer(),
              const Text("Designed for low-end devices with ❤️",
                  style: TextStyle(fontSize: 10, color: Colors.grey)),
              const SizedBox(height: 10),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildOptionCard(
      {required String title,
      required String subtitle,
      required IconData icon,
      required Color color,
      required Color iconColor,
      required VoidCallback onTap,
      required bool isLoading,
      bool isGoogle = false}) {
    return GestureDetector(
      onTap: isLoading ? null : onTap,
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: iconColor.withOpacity(0.3)),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration:
                  BoxDecoration(color: Colors.white, shape: BoxShape.circle),
              child: isLoading && isGoogle
                  ? SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: iconColor))
                  : Icon(icon, color: iconColor, size: 28),
            ),
            const SizedBox(width: 15),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                          color: AppColors.textDark)),
                  Text(subtitle,
                      style: const TextStyle(fontSize: 12, color: Colors.grey)),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, color: Colors.grey),
          ],
        ),
      ),
    );
  }
}
