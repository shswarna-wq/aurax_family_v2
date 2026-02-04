import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AuraAISheet extends StatelessWidget {
  const AuraAISheet({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 30),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Icon
          Container(
            padding: const EdgeInsets.all(15),
            decoration: BoxDecoration(
              color: Colors.grey.shade100,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.smart_toy_outlined,
                size: 40, color: Colors.grey),
          ),

          const SizedBox(height: 20),

          // Text
          Text(
            "AI Module Disabled",
            style: GoogleFonts.poppins(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.black87),
          ),

          const SizedBox(height: 10),

          Text(
            "This feature has been removed to optimize performance.",
            textAlign: TextAlign.center,
            style: GoogleFonts.roboto(fontSize: 14, color: Colors.grey),
          ),

          const SizedBox(height: 30),
        ],
      ),
    );
  }
}
