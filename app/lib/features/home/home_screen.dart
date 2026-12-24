import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:path/path.dart' as p;

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_theme.dart';
import '../../core/photos/photo_capture.dart';
import '../../data/geolocation.dart';
import '../../data/db/database.dart';
import '../../data/providers.dart';
import '../../data/repositories/find_repository.dart';
import '../../l10n/app_localizations.dart';
import '../../shared/widgets/find_card.dart';
import '../../shared/widgets/plus_one_button.dart';
import '../../shared/widgets/shroom_icon.dart';
import '../../shared/widgets/shroom_tab_bar.dart';
import '../backup/backup_screen.dart';
import '../record/record_flow_screen.dart';
import '../species/species_screen.dart';

class CurrentDay extends Notifier<DateTime> {
  Timer? _timer;
  AppLifecycleListener? _listener;

  DateTime _dayOf(DateTime moment) =>
      DateTime(moment.year, moment.month, moment.day);

  void _scheduleNextRefresh() {
    _timer?.cancel();
    final now = DateTime.now();
    final nextMidnight = DateTime(now.year, now.month, now.day + 1);
    _timer = Timer(nextMidnight.difference(now), () {
      state = _dayOf(DateTime.now());
      _scheduleNextRefresh();
    });
  }

  void _refresh() {
    final today = _dayOf(DateTime.now());
    if (today != state) state = today;
    _scheduleNextRefresh();
  }

  @override
  DateTime build() {
    ref.onDispose(() {
      _timer?.cancel();
      _listener?.dispose();
    });
    _scheduleNextRefresh();
    _listener = AppLifecycleListener(onShow: _refresh);
    return _dayOf(DateTime.now());
  }
}

final currentDayProvider = NotifierProvider.autoDispose<CurrentDay, DateTime>(
  CurrentDay.new,
);

final todayFindsProvider = Provider.autoDispose<List<FindWithDetails>>((ref) {
  final day = ref.watch(currentDayProvider);
  final finds = ref.watch(findsProvider).value ?? const <FindWithDetails>[];
  return finds
      .where((entry) => DateUtils.isSameDay(entry.find.foundAt, day))
      .toList();
});

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final day = ref.watch(currentDayProvider);
    final today = ref.watch(todayFindsProvider);

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Positioned.fill(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.screenHorizontal,
                  6,
                  AppSpacing.screenHorizontal,
                  130,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _BrandRow(
                      title: l10n.appTitle,
                      onOpenData: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const BackupScreen(),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    _GreetingHeader(
                      eyebrow: _todayEyebrow(context, day),
                      title: l10n.homeGreeting,
                    ),
                    const SizedBox(height: 16),
                    _TodaySection(entries: today),
                  ],
                ),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: IgnorePointer(
                child: Container(
                  height: 96,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        AppColors.bg.withValues(alpha: 0),
                        AppColors.bg.withValues(alpha: 0.95),
                        AppColors.bg,
                      ],
                      stops: [0, 0.35, 1],
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              left: AppSpacing.screenHorizontal,
              right: AppSpacing.screenHorizontal,
              bottom: 22,
              child: _RecordCta(label: l10n.homeRecord),
            ),
          ],
        ),
      ),
      bottomNavigationBar: const ShroomTabBar(),
    );
  }

  String _todayEyebrow(BuildContext context, DateTime day) {
    final locale = Localizations.localeOf(context).toString();
    return DateFormat('EEEE d MMMM', locale).format(day).toUpperCase();
  }
}

class _BrandRow extends StatelessWidget {
  const _BrandRow({required this.title, required this.onOpenData});

  final String title;
  final VoidCallback onOpenData;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(7),
          child: Image.asset(
            'assets/branding/app-icon-badge.png',
            width: 22,
            height: 22,
            excludeFromSemantics: true,
          ),
        ),
        const SizedBox(width: 9),
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              fontFamily: AppTheme.displayFont,
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: AppColors.forestDeep,
            ),
          ),
        ),
        IconButton(
          onPressed: onOpenData,
          tooltip: AppLocalizations.of(context).semanticsOpenData,
          icon: const Icon(
            Icons.settings_outlined,
            color: AppColors.forestDeep,
          ),
        ),
      ],
    );
  }
}

class _GreetingHeader extends StatelessWidget {
  const _GreetingHeader({required this.eyebrow, required this.title});

  final String eyebrow;
  final String title;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          eyebrow,
          style: const TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.08,
            color: AppColors.muted,
          ),
        ),
        const SizedBox(height: 2),
        Text(title, style: Theme.of(context).textTheme.displaySmall),
      ],
    );
  }
}

class _TodaySection extends ConsumerWidget {
  const _TodaySection({required this.entries});

  final List<FindWithDetails> entries;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);

    if (entries.isEmpty) {
      return Text(
        l10n.homeEmptyToday,
        style: const TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w400,
          color: AppColors.muted,
        ),
      );
    }

    final total = entries.fold(0, (sum, entry) => sum + entry.find.count);
    final groups = _grouped(entries);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Text(
              l10n.homeTodaySection,
              style: const TextStyle(
                fontSize: 16.5,
                fontWeight: FontWeight.w800,
                color: AppColors.ink,
              ),
            ),
            const SizedBox(width: 8),
            Text(
              l10n.mushroomCount(total),
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w400,
                color: AppColors.muted,
              ),
            ),
          ],
        ),
        const SizedBox(height: 9),
        for (var i = 0; i < groups.length; i++) ...[
          if (i > 0) const SizedBox(height: 10),
          _TodayFindCard(entries: groups[i]),
        ],
      ],
    );
  }

  List<List<FindWithDetails>> _grouped(List<FindWithDetails> entries) {
    final groups = <String, List<FindWithDetails>>{};
    final order = <String>[];
    for (final entry in entries) {
      final key = '${entry.species.id}:${entry.find.uncertain}';
      if (groups.containsKey(key)) {
        groups[key]!.add(entry);
      } else {
        groups[key] = [entry];
        order.add(key);
      }
    }
    return [for (final key in order) groups[key]!];
  }
}

class _TodayFindCard extends ConsumerWidget {
  const _TodayFindCard({required this.entries});

  final List<FindWithDetails> entries;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final latest = entries.first;
    final count = entries.fold(0, (sum, entry) => sum + entry.find.count);
    return FindCard(
      speciesName: latest.species.name,
      photoFileName: latest.photos.isEmpty
          ? null
          : latest.photos.first.fileName,
      count: count,
      countChip: true,
      uncertain: latest.find.uncertain,
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 6,
        children: [
          _CameraIconButton(onPressed: () => _addPhotoToFind(context, ref)),
          PlusOneButton(
            onPressed: () => ref
                .read(findRepositoryProvider)
                .incrementQuantity(latest.find.id),
          ),
        ],
      ),
      onTap: () => _openSpecies(context),
    );
  }

  void _openSpecies(BuildContext context) {
    final species = entries.first.species;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            SpeciesScreen(speciesId: species.id, speciesName: species.name),
      ),
    );
  }

  Future<void> _addPhotoToFind(BuildContext context, WidgetRef ref) async {
    final source = await pickPhotoSource(context);
    if (source == null || !context.mounted) return;
    try {
      final photo = await capturePhoto(ref.read(photoStoreProvider), source);
      if (photo == null) return;
      await ref
          .read(findRepositoryProvider)
          .addPhoto(
            entries.first.find.id,
            DraftPhoto(
              fileName: p.basename(photo.file.path),
              latitude: photo.latitude,
              longitude: photo.longitude,
              takenAt: photo.takenAt,
            ),
          );
    } on PhotoCaptureFailure {
      if (context.mounted) showPhotoError(context);
    }
  }
}

class _CameraIconButton extends StatelessWidget {
  const _CameraIconButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: AppLocalizations.of(context).semanticsAddPhotoToFind,
      child: Material(
        color: AppColors.surface,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          side: const BorderSide(color: AppColors.line),
        ),
        child: InkWell(
          onTap: onPressed,
          child: const SizedBox(
            width: 46,
            height: 46,
            child: Center(
              child: ShroomIcon('camera', size: 20, color: AppColors.ink),
            ),
          ),
        ),
      ),
    );
  }
}

class _RecordCta extends ConsumerWidget {
  const _RecordCta({required this.label});

  final String label;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadius.card),
        boxShadow: [
          BoxShadow(
            color: AppColors.forest.withValues(alpha: 0.28),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: FilledButton.icon(
        onPressed: () {
          ref.invalidate(currentLocationProvider);
          Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => const RecordFlowScreen()),
          );
        },
        style: FilledButton.styleFrom(
          elevation: 0,
          backgroundColor: AppColors.forest,
          foregroundColor: AppColors.onPrimaryButton,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.card),
          ),
          minimumSize: const Size.fromHeight(56),
          textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
        ),
        icon: const ShroomIcon(
          'camera',
          size: 20,
          color: AppColors.onPrimaryButton,
        ),
        label: Text(label),
      ),
    );
  }
}
