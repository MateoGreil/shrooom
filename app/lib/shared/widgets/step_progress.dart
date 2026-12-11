import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../l10n/app_localizations.dart';

class StepProgress extends StatelessWidget {
  const StepProgress({super.key, required this.current});

  final int current;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final labels = [
      l10n.recordStepPhoto,
      l10n.recordStepSpecies,
      l10n.recordStepLocation,
    ];
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < labels.length; i++) ...[
          if (i > 0) const SizedBox(width: 6),
          Expanded(
            child: _StepSegment(
              label: labels[i],
              reached: i <= current,
              active: i == current,
            ),
          ),
        ],
      ],
    );
  }
}

class _StepSegment extends StatelessWidget {
  const _StepSegment({
    required this.label,
    required this.reached,
    required this.active,
  });

  final String label;
  final bool reached;
  final bool active;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      selected: active,
      child: Column(
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            height: 5,
            decoration: BoxDecoration(
              color: reached ? AppColors.forest : AppColors.lineStrong,
              borderRadius: BorderRadius.circular(999),
            ),
          ),
          const SizedBox(height: 7),
          Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              letterSpacing: 13 * 0.03,
              color: active ? AppColors.forest : AppColors.muted,
            ),
          ),
        ],
      ),
    );
  }
}
