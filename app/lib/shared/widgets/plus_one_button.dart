import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_colors.dart';
import '../../l10n/app_localizations.dart';

class PlusOneButton extends StatelessWidget {
  const PlusOneButton({super.key, this.onPressed});

  final VoidCallback? onPressed;

  void _tap() {
    HapticFeedback.lightImpact();
    onPressed?.call();
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: AppLocalizations.of(context).semanticsPlusOne,
      child: Material(
        color: AppColors.forest,
        clipBehavior: Clip.antiAlias,
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: InkWell(
          onTap: onPressed == null ? null : _tap,
          child: const SizedBox(
            width: 46,
            height: 46,
            child: Center(
              child: Text(
                '+1',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: AppColors.onPrimaryButton,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
