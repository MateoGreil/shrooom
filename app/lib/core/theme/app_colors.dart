import 'package:flutter/material.dart';

abstract final class AppColors {
  static const bg = Color(0xFFF6F1E4);
  static const surface = Color(0xFFFDFAF1);
  static const surfaceAlt = Color(0xFFF3EEDD);
  static const ink = Color(0xFF252E20);
  static const muted = Color(0xFF5E6850);

  static const forest = Color(0xFF2C5134);
  static const forestDeep = Color(0xFF22402A);
  static const forestTint = Color(0xFFE3EAD5);
  static const forestLine = Color(0xFFC6D2B4);

  static const terra = Color(0xFFB4552E);
  static const terraInk = Color(0xFF9E4A24);
  static const terraTint = Color(0xFFF6E4D4);

  static const earth = Color(0xFF6D5136);

  static const ocre = Color(0xFFC08A2D);
  static const ocreInk = Color(0xFF8F6420);
  static const forestHover = Color(0xFF31613B);

  static const line = Color(0xFFE4DCC6);
  static const lineStrong = Color(0xFFD2C7A8);

  static const onForest = Color(0xFFFDFAF1);
  static const onPrimaryButton = Color(0xFFFDFBF2);

  static const okBg = Color(0xFF2F6B41);
  static const toxicBg = Color(0xFFA35706);
  static const toxicTint = Color(0xFFF5E8C7);
  static const toxicInk = Color(0xFF7A4A08);
  static const deadlyBg = Color(0xFFB3261E);
  static const deadlyTint = Color(0xFFF8DED7);
  static const deadlyInk = Color(0xFF8F1D16);

  static const spotPalette = [
    forest,
    ocre,
    terra,
    earth,
    muted,
    ocreInk,
    forestHover,
    toxicBg,
    toxicInk,
    okBg,
  ];

  static List<BoxShadow> get cardShadow => [
        BoxShadow(
          color: const Color(0xFF262E1E).withValues(alpha: 0.10),
          blurRadius: 24,
          offset: const Offset(0, 8),
        ),
      ];

  static List<BoxShadow> get liftShadow => [
        BoxShadow(
          color: const Color(0xFF262E1E).withValues(alpha: 0.16),
          blurRadius: 30,
          offset: const Offset(0, 12),
        ),
      ];

  static List<BoxShadow> get segmentShadow => [
        BoxShadow(
          color: const Color(0xFF262E1E).withValues(alpha: 0.14),
          blurRadius: 4,
          offset: const Offset(0, 1),
        ),
      ];
}

abstract final class AppRadius {
  static const sm = 10.0;
  static const md = 14.0;
  static const card = 16.0;
  static const lg = 18.0;
  static const xl = 22.0;
}
