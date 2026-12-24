import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import 'shroom_back_button.dart';

class DetailTopBar extends StatelessWidget {
  const DetailTopBar({super.key, required this.title, this.trailing});

  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 48,
      child: NavigationToolbar(
        leading: const ShroomBackButton(),
        middle: Semantics(
          header: true,
          child: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: AppColors.muted,
            ),
          ),
        ),
        trailing: trailing,
        middleSpacing: 12,
      ),
    );
  }
}
