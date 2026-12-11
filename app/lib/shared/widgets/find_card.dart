import 'dart:io';

import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

class FindCard extends StatelessWidget {
  const FindCard({
    super.key,
    required this.speciesName,
    this.photo,
    this.nameChips = const [],
    this.trailing = const [],
    this.onTap,
    this.gap = 12,
  });

  final String speciesName;
  final File? photo;
  final List<Widget> nameChips;
  final List<Widget> trailing;
  final VoidCallback? onTap;
  final double gap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.card),
        side: const BorderSide(color: AppColors.line),
      ),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Row(
            children: [
              _thumbnail,
              SizedBox(width: gap),
              Expanded(
                child: Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    Text(
                      speciesName,
                      style: const TextStyle(
                        fontSize: 17.5,
                        fontWeight: FontWeight.w800,
                        color: AppColors.ink,
                      ),
                    ),
                    ...nameChips,
                  ],
                ),
              ),
              for (final widget in trailing) ...[
                SizedBox(width: gap),
                widget,
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget get _thumbnail {
    if (photo == null) {
      return Container(
        width: 64,
        height: 64,
        decoration: BoxDecoration(
          color: AppColors.surfaceAlt,
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
      );
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: Image.file(photo!, width: 64, height: 64, fit: BoxFit.cover),
    );
  }
}
