import 'package:flutter/material.dart';

class AppTheme {
  // ================= COULEURS =================
  static const Color primaryBlue = Color(0xFF1565C0);
  static const Color pharmacyGreen = Color(0xFF2E7D32);
  static const Color dangerRed = Color(0xFFC62828);
  static const Color textBlack = Colors.black;
  static const Color white = Colors.white;

  // ================= BORDURES =================
  static OutlineInputBorder inputBorder() {
    return OutlineInputBorder(
      borderRadius: BorderRadius.circular(18), // ARRONDI VISIBLE
      borderSide: const BorderSide(
        color: primaryBlue,
        width: 2.5, // BLEU BIEN MARQUÉ
      ),
    );
  }

  // ================= BOUTONS =================
  static ButtonStyle primaryButton() {
    return ElevatedButton.styleFrom(
      backgroundColor: pharmacyGreen,
      padding: const EdgeInsets.symmetric(
        horizontal: 36,
        vertical: 14,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(26),
      ),
    );
  }

  static ButtonStyle dangerButton() {
    return ElevatedButton.styleFrom(
      backgroundColor: dangerRed,
      padding: const EdgeInsets.symmetric(
        horizontal: 36,
        vertical: 14,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(26),
      ),
    );
  }

  // ================= TEXTES =================
  static const TextStyle title = TextStyle(
    color: textBlack,
    fontSize: 18,
    fontWeight: FontWeight.w600,
  );

  static const TextStyle link = TextStyle(
    color: primaryBlue,
    fontSize: 14,
    fontWeight: FontWeight.w500,
  );
}
