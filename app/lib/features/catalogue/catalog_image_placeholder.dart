import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../shared/widgets/shroom_icon.dart';

class CatalogImagePlaceholder extends StatelessWidget {
  const CatalogImagePlaceholder({
    super.key,
    required this.height,
    this.width,
    this.radius = AppRadius.sm,
    this.icon = 'mushroom',
    this.iconSize = 24,
    this.semanticLabel,
  });

  final double height;
  final double? width;
  final double radius;
  final String icon;
  final double iconSize;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final placeholder = Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: AppColors.surfaceAlt,
        borderRadius: BorderRadius.all(Radius.circular(radius)),
      ),
      child: Center(
        child: ShroomIcon(icon, size: iconSize, color: AppColors.muted),
      ),
    );
    final label = semanticLabel;
    if (label == null) return placeholder;
    return Semantics(label: label, child: placeholder);
  }
}
