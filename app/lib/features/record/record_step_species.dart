import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../l10n/app_localizations.dart';
import '../../shared/widgets/app_date_format.dart';
import '../../shared/widgets/flow_footer.dart';
import '../../shared/widgets/quantity_stepper.dart';
import '../../shared/widgets/toggle_card.dart';
import '../catalogue/catalogue_screen.dart';
import 'record_controller.dart';
import 'record_step_scaffold.dart';

class RecordStepSpecies extends ConsumerStatefulWidget {
  const RecordStepSpecies({
    super.key,
    required this.onCancel,
    this.cancelLabel,
    required this.onContinue,
  });

  final VoidCallback onCancel;
  final String? cancelLabel;
  final VoidCallback onContinue;

  @override
  ConsumerState<RecordStepSpecies> createState() => _RecordStepSpeciesState();
}

class _RecordStepSpeciesState extends ConsumerState<RecordStepSpecies> {
  Future<void> _pickFoundAt() async {
    final current =
        ref.read(recordControllerProvider).foundAt ?? DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: current,
      firstDate: DateTime(2000),
      lastDate: DateTime.now(),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(current),
    );
    if (time == null || !mounted) return;
    ref
        .read(recordControllerProvider.notifier)
        .setFoundAt(
          DateTime(date.year, date.month, date.day, time.hour, time.minute),
        );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final draft = ref.watch(recordControllerProvider);
    final controller = ref.read(recordControllerProvider.notifier);
    return RecordStepScaffold(
      step: 1,
      title: l10n.recordStep2Title,
      subtitle: l10n.recordStep2Subtitle,
      onCancel: widget.onCancel,
      cancelLabel: widget.cancelLabel,
      titleTrailing: draft.photos.isEmpty
          ? null
          : ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.memory(
                draft.photos.first.thumbnail,
                width: 56,
                height: 56,
                fit: BoxFit.cover,
                cacheWidth: (56 * MediaQuery.devicePixelRatioOf(context))
                    .round(),
                gaplessPlayback: true,
                excludeFromSemantics: true,
              ),
            ),
      footer: FlowFooter(
        label: l10n.actionContinue,
        onPressed: draft.hasSpecies ? widget.onContinue : null,
      ),
      children: [
        CatalogSpeciesField(
          name: draft.selectedSpecies?.displayName,
          onSelected: controller.selectSpecies,
        ),
        const SizedBox(height: 12),
        ToggleCard(
          title: l10n.recordNotSure,
          help: l10n.recordNotSureHelp,
          value: draft.uncertain,
          onChanged: controller.setUncertain,
        ),
        const SizedBox(height: 10),
        _QuantityCard(
          title: l10n.recordQuantity,
          value: draft.quantity,
          onChanged: controller.setQuantity,
        ),
        const SizedBox(height: 10),
        _DateCard(
          title: l10n.harvestDateLabel,
          value: draft.foundAt ?? DateTime.now(),
          onTap: _pickFoundAt,
        ),
      ],
    );
  }
}

class _QuantityCard extends StatelessWidget {
  const _QuantityCard({
    required this.title,
    required this.value,
    required this.onChanged,
  });

  final String title;
  final int value;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.line),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: const TextStyle(
                fontSize: 16.5,
                fontWeight: FontWeight.w800,
                color: AppColors.ink,
              ),
            ),
          ),
          const SizedBox(width: 12),
          QuantityStepper(value: value, onChanged: onChanged),
        ],
      ),
    );
  }
}

class _DateCard extends StatelessWidget {
  const _DateCard({
    required this.title,
    required this.value,
    required this.onTap,
  });

  final String title;
  final DateTime value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.line),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(
                fontSize: 16.5,
                fontWeight: FontWeight.w800,
                color: AppColors.ink,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              shortDateTime(context, value),
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: AppColors.forest,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
