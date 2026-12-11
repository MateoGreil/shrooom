import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import 'buttons.dart';

class FlowFooter extends StatelessWidget {
  const FlowFooter({super.key, required this.label, this.icon, this.onPressed});

  final String label;
  final String? icon;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.line)),
      ),
      child: Padding(
        padding: EdgeInsets.fromLTRB(20, 12, 20, 14 + bottomInset),
        child: PrimaryButton(
          label: label,
          icon: icon,
          onPressed: onPressed,
          big: true,
        ),
      ),
    );
  }
}
