import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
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

  Future<void> _cancel() async {
    if (_closing) return;
    _closing = true;
    final navigator = Navigator.of(context);
    await ref.read(recordControllerProvider.notifier).discard();
    if (!mounted) return;
    setState(() => _step = 0);
    if (navigator.canPop()) {
      navigator.pop();
    } else {
      _closing = false;
    }
  }

  void _onSaved() {
    Navigator.of(context).popUntil((route) => route.isFirst);
    if (mounted) setState(() => _step = 0);
  }

  void _onBack() {
    if (_step > 0) {
      _goTo(_step - 1);
    } else {
      _cancel();
    }
  }

  Widget _buildStep() {
    return switch (_step) {
      0 => RecordStepPhoto(onCancel: _cancel, onContinue: () => _goTo(1)),
      1 => RecordStepSpecies(onCancel: _cancel, onContinue: () => _goTo(2)),
      _ => RecordStepLocation(onCancel: _cancel, onSaved: _onSaved),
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
