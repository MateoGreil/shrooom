import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import 'find_card.dart';
import 'shroom_icon.dart';

class CardIcon extends StatelessWidget {
  const CardIcon(
    this.name, {
    super.key,
    this.background = AppColors.forestTint,
    this.color = AppColors.forest,
  });

  final String name;
  final Color background;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 38,
      height: 38,
      decoration: BoxDecoration(
        color: background,
        borderRadius: const BorderRadius.all(Radius.circular(12)),
      ),
      child: Center(child: ShroomIcon(name, size: 20, color: color)),
    );
  }
}

class LinkCard extends StatelessWidget {
  const LinkCard({
    super.key,
    required this.leading,
    required this.title,
    this.subtitle,
    required this.onTap,
    this.detail,
  });

  final Widget leading;
  final String title;
  final String? subtitle;
  final VoidCallback onTap;
  final String? detail;

  @override
  Widget build(BuildContext context) {
    return FindCard(
      leading: leading,
      speciesName: title,
      subtitle: subtitle,
      onTap: onTap,
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 8,
        children: [
          if (detail case final detail?)
            Text(
              detail,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: AppColors.muted,
              ),
            ),
          const ShroomIcon('chevron-right', size: 20, color: AppColors.muted),
        ],
      ),
    );
  }
}
