import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import 'dashed_border.dart';
import 'shroom_icon.dart';

class SuggestionCard extends StatelessWidget {
  const SuggestionCard({
    super.key,
    required this.title,
    this.subtitle,
    this.icon = 'clock',
    this.selected = false,
    required this.onTap,
  }) : _create = false;

  const SuggestionCard.create({
    super.key,
    required this.title,
    required this.onTap,
  }) : subtitle = null,
       icon = 'plus',
       selected = false,
       _create = true;

  final String title;
  final String? subtitle;
  final String icon;
  final bool selected;
  final VoidCallback onTap;
  final bool _create;

  @override
  Widget build(BuildContext context) {
    final iconColor = _create
        ? AppColors.terraInk
        : selected
        ? AppColors.forest
        : AppColors.muted;
    final content = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          ShroomIcon(icon, size: 20, color: iconColor),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: _create ? AppColors.terraInk : AppColors.ink,
                  ),
                ),
                if (subtitle != null)
                  Text(
                    subtitle!,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppColors.muted,
                    ),
                  ),
              ],
            ),
          ),
          if (selected) ...[
            const SizedBox(width: 12),
            const ShroomIcon('check', size: 20, color: AppColors.forest),
          ],
        ],
      ),
    );

    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: _create
            ? AppColors.surface.withValues(alpha: 0)
            : AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: _create
              ? BorderSide.none
              : BorderSide(
                  color: selected ? AppColors.forest : AppColors.line,
                  width: selected ? 1.5 : 1,
                ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: _create
              ? CustomPaint(
                  painter: const DashedRRectPainter(
                    color: AppColors.lineStrong,
                    strokeWidth: 1.5,
                    radius: 16,
                  ),
                  child: content,
                )
              : content,
        ),
      ),
    );
  }
}
