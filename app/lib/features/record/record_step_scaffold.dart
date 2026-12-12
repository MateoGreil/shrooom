import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../l10n/app_localizations.dart';
import '../../shared/widgets/flow_footer.dart';
import '../../shared/widgets/step_progress.dart';

class RecordStepScaffold extends StatelessWidget {
  const RecordStepScaffold({
    super.key,
    required this.step,
    this.showProgress = true,
    required this.title,
    required this.subtitle,
    required this.onCancel,
    this.cancelLabel,
    required this.footer,
    required this.children,
    this.titleTrailing,
    this.physics,
  });

  final int step;
  final bool showProgress;
  final String title;
  final String subtitle;
  final VoidCallback onCancel;
  final String? cancelLabel;
  final FlowFooter footer;
  final List<Widget> children;
  final Widget? titleTrailing;
  final ScrollPhysics? physics;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final titleStyle = Theme.of(context).textTheme.headlineMedium!.copyWith(
      fontSize: 26,
      fontWeight: const FontWeight(640),
      height: 1.12,
      color: AppColors.ink,
    );
    return Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            physics: physics,
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton(
                    onPressed: onCancel,
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.muted,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 0,
                        vertical: 10,
                      ),
                      minimumSize: const Size(44, 44),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      textStyle: const TextStyle(
                        fontFamily: AppTheme.uiFont,
                        fontSize: 16.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    child: Text(cancelLabel ?? l10n.actionCancel),
                  ),
                ),
                const SizedBox(height: 6),
                if (showProgress) StepProgress(current: step),
                const SizedBox(height: 22),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Semantics(
                        header: true,
                        child: Text(title, style: titleStyle),
                      ),
                    ),
                    if (titleTrailing != null) ...[
                      const SizedBox(width: 14),
                      titleTrailing!,
                    ],
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w400,
                    color: AppColors.muted,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 18),
                ...children,
              ],
            ),
          ),
        ),
        footer,
      ],
    );
  }
}
