import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../core/theme/app_colors.dart';

/// Icône SVG extraite de la planche de design (`assets/icons/<name>.svg`).
/// La couleur remplace `currentColor` dans le SVG.
class ShroomIcon extends StatelessWidget {
  const ShroomIcon(
    this.name, {
    super.key,
    this.size = 22,
    this.color,
  });

  final String name;
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return SvgPicture.asset(
      'assets/icons/$name.svg',
      width: size,
      height: size,
      theme: SvgTheme(currentColor: color ?? AppColors.ink),
    );
  }
}
