import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import 'dashed_border.dart';
import 'shroom_icon.dart';

const double photoTileSize = 104;

class PhotoTile extends StatelessWidget {
  const PhotoTile({
    super.key,
    required this.bytes,
    required this.removeLabel,
    required this.onRemove,
    this.size = photoTileSize,
  });

  final Uint8List bytes;
  final String removeLabel;
  final VoidCallback onRemove;
  final double size;

  @override
  Widget build(BuildContext context) {
    final pixelRatio = MediaQuery.devicePixelRatioOf(context);
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        children: [
          Positioned.fill(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.memory(
                bytes,
                fit: BoxFit.cover,
                cacheWidth: (size * pixelRatio).round(),
                gaplessPlayback: true,
                errorBuilder: (_, _, _) =>
                    const ColoredBox(color: AppColors.surfaceAlt),
              ),
            ),
          ),
          Positioned(
            top: 4,
            right: 4,
            child: Semantics(
              button: true,
              label: removeLabel,
              excludeSemantics: true,
              child: GestureDetector(
                onTap: onRemove,
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    shape: BoxShape.circle,
                    boxShadow: AppColors.liftShadow,
                  ),
                  child: const Center(
                    child: ShroomIcon('close', size: 18, color: AppColors.ink),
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

class PhotoAddTile extends StatelessWidget {
  const PhotoAddTile({
    super.key,
    required this.semanticLabel,
    required this.onTap,
    this.size = photoTileSize,
  });

  final String semanticLabel;
  final VoidCallback onTap;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: semanticLabel,
      excludeSemantics: true,
      child: Material(
        color: AppColors.bg.withValues(alpha: 0),
        borderRadius: BorderRadius.circular(12),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: CustomPaint(
            painter: const DashedRRectPainter(
              color: AppColors.lineStrong,
              strokeWidth: 2,
              radius: 12,
            ),
            child: SizedBox(
              width: size,
              height: size,
              child: const Center(
                child: ShroomIcon('plus', size: 26, color: AppColors.muted),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
