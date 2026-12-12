import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../data/catalog/catalog_favorites_repository.dart';
import '../../data/db/database.dart';
import '../../data/providers.dart';
import '../../data/repositories/find_repository.dart';
import '../../l10n/app_localizations.dart';
import '../../shared/widgets/app_date_format.dart';
import '../../shared/widgets/find_card.dart';
import '../../shared/widgets/segmented_control.dart';
import '../../shared/widgets/shroom_tab_bar.dart';
import '../catalogue/catalogue_screen.dart';
import '../harvest/harvest_screen.dart';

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

class _DaySection {
  _DaySection(this.day);

  final DateTime day;
  final List<FindWithDetails> finds = [];
  int total = 0;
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
    section.total += entry.find.count;
  }
  return sections;
}

class FindsScreen extends ConsumerWidget {
  const FindsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    ref.listen(tabIndexProvider, (previous, next) {
      if (previous == 1 || next != 1) return;
      final favorites = ref.read(catalogFavoriteIdsProvider).value;
      if (favorites != null && favorites.isNotEmpty) {
        ref.read(catalogueFiltersProvider.notifier).selectFavoritesOnly(true);
      }
    });
    final finds =
        ref.watch(allFindsProvider).value ?? const <FindWithDetails>[];
    final mode = ref.watch(findsListModeProvider);

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            _FindsHeader(
              mode: mode,
              onModeSelected: (next) {
                FocusScope.of(context).unfocus();
                ref.read(findsListModeProvider.notifier).select(next);
              },
            ),
            Expanded(
              child: mode == 0
                  ? const CatalogueBrowser()
                  : finds.isEmpty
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
  const _FindsHeader({required this.mode, required this.onModeSelected});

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
                  style: const TextStyle(
                    fontFamily: AppTheme.displayFont,
                    fontSize: 30,
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink,
                    height: 1.08,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 13),
          SegmentedControl<int>(
            segments: [
              Segment(value: 0, label: l10n.findsBySpecies),
              Segment(value: 1, label: l10n.findsByDate),
            ],
            selected: mode,
            onChanged: onModeSelected,
          ),
        ],
      ),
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
    count: entry.find.count,
    countChip: true,
    uncertain: entry.find.uncertain,
    onTap: () => Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => HarvestScreen(findId: entry.find.id),
      ),
    ),
  );
}
