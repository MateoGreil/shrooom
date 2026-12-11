import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import 'shroom_icon.dart';

class LocationCard extends StatelessWidget {
  const LocationCard({
    super.key,
    required this.title,
    this.subtitle,
    required this.recenterLabel,
    this.onRecenter,
  });

  final String title;
  final String? subtitle;
  final String recenterLabel;
  final VoidCallback? onRecenter;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.line),
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: AppColors.terraTint,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Center(
              child: ShroomIcon('pin', size: 20, color: AppColors.terraInk),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 16.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.ink,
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
          const SizedBox(width: 12),
          Semantics(
            button: true,
            label: recenterLabel,
            excludeSemantics: true,
            child: Material(
              color: AppColors.surface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: const BorderSide(color: AppColors.line),
              ),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: onRecenter,
                child: const SizedBox(
                  width: 40,
                  height: 40,
                  child: Center(
                    child: ShroomIcon(
                      'crosshair',
                      size: 20,
                      color: AppColors.forest,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
