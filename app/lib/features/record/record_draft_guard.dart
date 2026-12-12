import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../l10n/app_localizations.dart';
import 'record_controller.dart';

bool hasDraftInput(WidgetRef ref) {
  final draft = ref.read(recordControllerProvider);
  return draft.photos.isNotEmpty || draft.hasSpecies;
}

Future<bool> confirmDiscardDraft(BuildContext context, WidgetRef ref) async {
  final l10n = AppLocalizations.of(context);
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text(l10n.recordDiscardTitle),
      content: Text(l10n.recordDiscardConfirm),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext, false),
          child: Text(l10n.actionCancel),
        ),
        TextButton(
          style: TextButton.styleFrom(foregroundColor: AppColors.terraInk),
          onPressed: () => Navigator.pop(dialogContext, true),
          child: Text(l10n.recordDiscardAction),
        ),
      ],
    ),
  );
  if (confirmed != true) return false;
  await ref.read(recordControllerProvider.notifier).discard();
  return true;
}
