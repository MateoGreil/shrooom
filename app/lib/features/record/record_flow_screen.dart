import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../l10n/app_localizations.dart';
import 'record_controller.dart';
import 'record_step_location.dart';
import 'record_step_photo.dart';
import 'record_step_species.dart';

class RecordFlowScreen extends ConsumerStatefulWidget {
  const RecordFlowScreen({super.key});

  @override
  ConsumerState<RecordFlowScreen> createState() => _RecordFlowScreenState();
}

class _RecordFlowScreenState extends ConsumerState<RecordFlowScreen> {
  int _step = 0;
  bool _closing = false;

  void _goTo(int step) {
    FocusScope.of(context).unfocus();
    setState(() => _step = step);
  }

  bool get _hasDraftInput {
    final draft = ref.read(recordControllerProvider);
    return draft.photos.isNotEmpty || draft.speciesQuery.trim().isNotEmpty;
  }

  Future<void> _cancel() async {
    if (_closing) return;
    final l10n = AppLocalizations.of(context);
    if (_hasDraftInput) {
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
      if (confirmed != true || !mounted) return;
    }
    _closing = true;
    final navigator = Navigator.of(context);
    await ref.read(recordControllerProvider.notifier).discard();
    if (!mounted) return;
    if (navigator.canPop()) {
      navigator.pop();
    } else {
      _closing = false;
      setState(() => _step = 0);
    }
  }

  void _onSaved() {
    final messenger = ScaffoldMessenger.maybeOf(context);
    final l10n = AppLocalizations.of(context);
    Navigator.of(context).popUntil((route) => route.isFirst);
    messenger?.showSnackBar(SnackBar(content: Text(l10n.recordSaved)));
  }

  void _onBack() {
    if (_step > 0) {
      _goTo(_step - 1);
    } else {
      _cancel();
    }
  }

  Widget _buildStep() {
    final l10n = AppLocalizations.of(context);
    final backLabel = _step > 0 ? l10n.actionBack : null;
    return switch (_step) {
      0 => RecordStepPhoto(onCancel: _cancel, onContinue: () => _goTo(1)),
      1 => RecordStepSpecies(
        onCancel: () => _goTo(0),
        cancelLabel: backLabel,
        onContinue: () => _goTo(2),
      ),
      _ => RecordStepLocation(
        onCancel: () => _goTo(1),
        cancelLabel: backLabel,
        onSaved: _onSaved,
      ),
    };
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(recordControllerProvider.select((draft) => draft.hasSpecies));
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _onBack();
      },
      child: Scaffold(
        backgroundColor: AppColors.bg,
        body: SafeArea(
          bottom: false,
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 180),
            switchInCurve: Curves.easeOut,
            switchOutCurve: Curves.easeOut,
            child: KeyedSubtree(key: ValueKey(_step), child: _buildStep()),
          ),
        ),
      ),
    );
  }
}
