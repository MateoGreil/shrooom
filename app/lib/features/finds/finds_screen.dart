import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../data/db/database.dart';
import '../../data/providers.dart';
import '../../data/repositories/find_repository.dart';
import '../../l10n/app_localizations.dart';
import '../../shared/widgets/app_date_format.dart';
import '../../shared/widgets/find_card.dart';
import '../../shared/widgets/shroom_tab_bar.dart';
import '../harvest/harvest_screen.dart';
import '../species/species_screen.dart';

class FindsListMode extends Notifier<int> {
  @override
  int build() => 0;

  void select(int index) => state = index;
}

final findsListModeProvider = NotifierProvider<FindsListMode, int>(
  FindsListMode.new,
);

final allFindsProvider = StreamProvider<List<FindWithDetails>>(
  (ref) => ref.watch(findRepositoryProvider).watchAll(),
);

class _SpeciesRow {
  _SpeciesRow(this.species);

  final SpeciesEntry species;
  String? photoFileName;
  int total = 0;
}

class _DaySection {
  _DaySection(this.day);

  final DateTime day;
  final List<FindWithDetails> finds = [];
  int total = 0;
}

List<_SpeciesRow> _groupedBySpecies(
  List<FindWithDetails> finds,
  List<SpeciesEntry> species,
) {
  final rows = <String, _SpeciesRow>{};
  for (final entry in finds) {
    final row = rows.putIfAbsent(
      entry.species.id,
      () => _SpeciesRow(entry.species),
    );
    row.total += entry.find.quantity ?? 1;
    row.photoFileName ??= entry.photos.isEmpty
        ? null
        : entry.photos.first.fileName;
  }
  final grouped = rows.values.toList();
  for (final entry in species) {
    if (rows.containsKey(entry.id)) continue;
    grouped.add(_SpeciesRow(entry));
  }
  return grouped;
}

List<_DaySection> _groupedByDay(List<FindWithDetails> finds) {
  final sections = <_DaySection>[];
  for (final entry in finds) {
    final foundAt = entry.find.foundAt;
    final day = DateTime(foundAt.year, foundAt.month, foundAt.day);
    if (sections.isEmpty || sections.last.day != day) {
      sections.add(_DaySection(day));
    }
    final section = sections.last;
    section.finds.add(entry);
    section.total += entry.find.quantity ?? 1;
  }
  return sections;
}

void _openSpecies(BuildContext context, SpeciesEntry species) {
  Navigator.push(
    context,
    MaterialPageRoute(
      builder: (_) =>
          SpeciesScreen(speciesId: species.id, speciesName: species.name),
    ),
  );
}

class FindsScreen extends ConsumerWidget {
  const FindsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final finds =
        ref.watch(allFindsProvider).value ?? const <FindWithDetails>[];
    final species = ref.watch(speciesProvider).value ?? const <SpeciesEntry>[];
    final mode = ref.watch(findsListModeProvider);
    final rows = _groupedBySpecies(finds, species);

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            _FindsHeader(
              speciesCount: rows.length,
              mode: mode,
              onModeSelected: (next) =>
                  ref.read(findsListModeProvider.notifier).select(next),
            ),
            Expanded(
              child: species.isEmpty && finds.isEmpty
                  ? Padding(
                      padding: const EdgeInsets.fromLTRB(16, 40, 16, 24),
                      child: Text(
                        l10n.journalEmpty,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 15,
                          color: AppColors.muted,
                          height: 1.5,
                        ),
                      ),
                    )
                  : mode == 0
                  ? _SpeciesListView(rows: rows)
                  : _DateListView(sections: _groupedByDay(finds)),
            ),
          ],
        ),
      ),
      bottomNavigationBar: const ShroomTabBar(),
    );
  }
}

class _FindsHeader extends StatelessWidget {
  const _FindsHeader({
    required this.speciesCount,
    required this.mode,
    required this.onModeSelected,
  });

  final int speciesCount;
  final int mode;
  final ValueChanged<int> onModeSelected;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.findsTitle,
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                const SizedBox(height: 3),
                Text(
                  l10n.speciesCount(speciesCount),
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w400,
                    color: AppColors.muted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 13),
          _SegmentedControl(mode: mode, onModeSelected: onModeSelected),
        ],
      ),
    );
  }
}

class _SegmentedControl extends StatelessWidget {
  const _SegmentedControl({required this.mode, required this.onModeSelected});

  final int mode;
  final ValueChanged<int> onModeSelected;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surfaceAlt,
        borderRadius: BorderRadius.all(Radius.circular(12)),
      ),
      padding: const EdgeInsets.all(3),
      child: Row(
        children: [
          Expanded(
            child: _Segment(
              label: l10n.findsBySpecies,
              active: mode == 0,
              onTap: () => onModeSelected(0),
            ),
          ),
          Expanded(
            child: _Segment(
              label: l10n.findsByDate,
              active: mode == 1,
              onTap: () => onModeSelected(1),
            ),
          ),
        ],
      ),
    );
  }
}

class _Segment extends StatelessWidget {
  const _Segment({
    required this.label,
    required this.active,
    required this.onTap,
  });

  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: active,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: active ? AppColors.surface : AppColors.clear,
            borderRadius: BorderRadius.circular(10),
            boxShadow: active ? AppColors.segmentShadow : null,
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: active ? AppColors.ink : AppColors.muted,
            ),
          ),
        ),
      ),
    );
  }
}

class _SpeciesListView extends StatelessWidget {
  const _SpeciesListView({required this.rows});

  final List<_SpeciesRow> rows;

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 2, 16, 24),
      itemCount: rows.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final row = rows[index];
        return FindCard(
          photoFileName: row.photoFileName,
          speciesName: row.species.name,
          count: row.total > 0 ? row.total : null,
          countChip: true,
          onTap: () => _openSpecies(context, row.species),
        );
      },
    );
  }
}

class _DateListView extends StatelessWidget {
  const _DateListView({required this.sections});

  final List<_DaySection> sections;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 2, 16, 24),
      children: [
        for (var i = 0; i < sections.length; i++) ...[
          if (i > 0) const SizedBox(height: 14),
          FindSectionTitle(
            label: harvestDay(context, sections[i].day),
            count: sections[i].total,
          ),
          const SizedBox(height: 9),
          for (var j = 0; j < sections[i].finds.length; j++) ...[
            if (j > 0) const SizedBox(height: 10),
            _findCard(context, sections[i].finds[j]),
          ],
        ],
      ],
    );
  }
}

Widget _findCard(BuildContext context, FindWithDetails entry) {
  return FindCard(
    photoFileName: entry.photos.isEmpty ? null : entry.photos.first.fileName,
    speciesName: entry.species.name,
    count: entry.find.quantity ?? 1,
    countChip: true,
    uncertain: entry.find.uncertain,
    onTap: () => Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => HarvestScreen(findId: entry.find.id),
      ),
    ),
  );
}
