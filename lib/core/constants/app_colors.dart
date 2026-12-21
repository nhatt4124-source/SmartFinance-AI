import 'package:flutter/material.dart';

class AppColors {
  // Primary brand colors (Tím, Xanh dương, Trắng)
  static const Color primary = Color(0xFF6C5CE7); // Deep Purple / Indigo
  static const Color primaryLight = Color(0xFFA29BFE);
  static const Color primaryDark = Color(0xFF4834D4);

  static const Color secondary = Color(0xFF0984E3); // Royal Blue
  static const Color secondaryLight = Color(0xFF74B9FF);
  static const Color secondaryDark = Color(0xFF005691);

  // Status & Transaction colors
  static const Color income = Color(0xFF00B894); // Mint Green
  static const Color incomeLight = Color(0xFF55EFC4);
  static const Color expense = Color(0xFFFF5252); // Soft Red
  static const Color expenseLight = Color(0xFFFF7675);

  static const Color warning = Color(0xFFF39C12); // Orange Warning (>=80%)
  static const Color danger = Color(0xFFD63031); // Red Danger (>=100%)
  static const Color success = Color(0xFF2ECC71); // Green Success
  static const Color info = Color(0xFF00CEC9); // Cyan Info

  // Neutral colors - Light Mode
  static const Color backgroundLight = Color(0xFFF8F9FD);
  static const Color surfaceLight = Color(0xFFFFFFFF);
  static const Color textPrimaryLight = Color(0xFF2D3436);
  static const Color textSecondaryLight = Color(0xFF636E72);
  static const Color dividerLight = Color(0xFFDFE6E9);

  // Neutral colors - Dark Mode
  static const Color backgroundDark = Color(0xFF121421);
  static const Color surfaceDark = Color(0xFF1E2235);
  static const Color textPrimaryDark = Color(0xFFF5F6FA);
  static const Color textSecondaryDark = Color(0xFFA4B0BE);
  static const Color dividerDark = Color(0xFF2F3542);

  // Gradients
  static const LinearGradient primaryGradient = LinearGradient(
    colors: [Color(0xFF6C5CE7), Color(0xFF0984E3)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient cardGradient = LinearGradient(
    colors: [Color(0xFF5A4AE3), Color(0xFF0077B6)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient incomeGradient = LinearGradient(
    colors: [Color(0xFF00B894), Color(0xFF00CEC9)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient expenseGradient = LinearGradient(
    colors: [Color(0xFFFF7675), Color(0xFFD63031)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient aiBadgeGradient = LinearGradient(
    colors: [Color(0xFF8E44AD), Color(0xFF3498DB)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}

