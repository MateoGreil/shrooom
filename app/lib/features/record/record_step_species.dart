import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../data/db/database.dart';
import '../../data/providers.dart';
import '../../l10n/app_localizations.dart';
import '../../shared/widgets/flow_footer.dart';
import '../../shared/widgets/quantity_stepper.dart';
import '../../shared/widgets/search_field.dart';
import '../../shared/widgets/suggestion_card.dart';
import '../../shared/widgets/toggle_card.dart';
import 'record_controller.dart';
import 'record_step_scaffold.dart';

final speciesSuggestionsProvider = StreamProvider.autoDispose
    .family<List<SpeciesEntry>, String>(
      (ref, query) => ref.watch(speciesRepositoryProvider).suggest(query),
    );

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
  late final TextEditingController _queryController;
  List<SpeciesEntry> _lastSuggestions = const [];
  bool _creating = false;

  @override
  void initState() {
    super.initState();
    _queryController = TextEditingController(
      text: ref.read(recordControllerProvider).speciesQuery,
    );
  }

  @override
  void dispose() {
    _queryController.dispose();
    super.dispose();
  }

  void _select(SpeciesEntry species) {
    final controller = ref.read(recordControllerProvider.notifier);
    controller.selectSpecies(id: species.id, name: species.name);
    controller.setSpeciesQuery(species.name);
    _queryController.value = TextEditingValue(
      text: species.name,
      selection: TextSelection.collapsed(offset: species.name.length),
    );
  }

  Future<void> _create() async {
    if (_creating) return;
    setState(() => _creating = true);
    try {
      await ref
          .read(recordControllerProvider.notifier)
          .createSpeciesFromQuery();
    } finally {
      if (mounted) setState(() => _creating = false);
    }
  }

  Future<void> _pickFoundAt() async {
    final current =
        ref.read(recordControllerProvider).foundAt ?? DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: current,
      firstDate: DateTime(2000),
      lastDate: DateTime.now().add(const Duration(days: 1)),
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

  static bool Function(SpeciesEntry) _sameName(String query) {
    final key = query.trim().toLowerCase();
    return (s) => s.name.trim().toLowerCase() == key;
  }

  bool _matchesExactly(List<SpeciesEntry> suggestions, String query) =>
      suggestions.any(_sameName(query));

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final draft = ref.watch(recordControllerProvider);
    final controller = ref.read(recordControllerProvider.notifier);
    final query = draft.speciesQuery;
    final suggestionsValue = ref.watch(
      speciesSuggestionsProvider(query.trim()),
    );
    final suggestions = suggestionsValue.value ?? _lastSuggestions;
    _lastSuggestions = suggestions;
    ref.listen<AsyncValue<List<SpeciesEntry>>>(
      speciesSuggestionsProvider(query.trim()),
      (_, next) {
        final exact = next.value?.where(_sameName(query)).firstOrNull;
        if (exact != null &&
            ref.read(recordControllerProvider).selectedSpeciesId != exact.id) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted) return;
            ref
                .read(recordControllerProvider.notifier)
                .selectSpecies(id: exact.id, name: exact.name);
          });
        }
      },
    );
    final showCreate =
        query.trim().isNotEmpty && !_matchesExactly(suggestions, query);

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
        SearchField(
          controller: _queryController,
          hint: l10n.recordSpeciesHint,
          clearLabel: l10n.semanticsClearSearch,
          autofocus: true,
          textInputAction: TextInputAction.done,
          onChanged: controller.setSpeciesQuery,
          onSubmitted: (_) {
            final draft = ref.read(recordControllerProvider);
            if (draft.hasSpecies) widget.onContinue();
          },
        ),
        const SizedBox(height: 12),
        for (final species in suggestions) ...[
          SuggestionCard(
            key: ValueKey(species.id),
            title: species.name,
            subtitle: l10n.recordAlreadyRegistered,
            selected: species.id == draft.selectedSpeciesId,
            onTap: () => _select(species),
          ),
          const SizedBox(height: 9),
        ],
        if (showCreate) ...[
          SuggestionCard.create(
            title: l10n.recordCreateSpecies(query.trim()),
            onTap: _create,
          ),
          const SizedBox(height: 9),
        ],
        const SizedBox(height: 9),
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
    final l10n = AppLocalizations.of(context);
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
              DateFormat('EEE d MMMM · HH:mm', l10n.localeName).format(value),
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
