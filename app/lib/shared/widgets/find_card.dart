import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../data/providers.dart';
import '../../l10n/app_localizations.dart';
import 'shroom_icon.dart';

class CountChip extends StatelessWidget {
  const CountChip({super.key, required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: const BoxDecoration(
        color: AppColors.surfaceAlt,
        borderRadius: BorderRadius.all(Radius.circular(999)),
      ),
      child: Text(
        AppLocalizations.of(context).harvestQuantityValue(count),
        style: const TextStyle(
          fontSize: 13.5,
          fontWeight: FontWeight.w800,
          color: AppColors.ink,
        ),
      ),
    );
  }
}

class UncertainChip extends StatelessWidget {
  const UncertainChip({super.key});

  @override
  Widget build(BuildContext context) {
    final label = AppLocalizations.of(context).findsUncertainChip;
    return Semantics(
      label: label,
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
        decoration: const BoxDecoration(
          color: AppColors.terraTint,
          borderRadius: BorderRadius.all(Radius.circular(999)),
        ),
        child: Text(
          label.toUpperCase(),
          softWrap: false,
          maxLines: 1,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.48,
            color: AppColors.terraInk,
          ),
        ),
      ),
    );
  }
}

class FindSectionTitle extends StatelessWidget {
  const FindSectionTitle({super.key, required this.label, required this.count});

  final String label;
  final int count;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Row(
      spacing: 8,
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        Text(
          label,
          style: Theme.of(context).textTheme.titleMedium!
              .copyWith(fontSize: 16.5),
        ),
        Text(
          l10n.mushroomCount(count),
          style: Theme.of(context).textTheme.bodySmall!
              .copyWith(fontSize: 14, fontWeight: FontWeight.w400),
        ),
      ],
    );
  }
}

class FindCard extends ConsumerWidget {
  const FindCard({
    super.key,
    this.photoFileName,
    required this.speciesName,
    this.subtitle,
    this.count,
    this.uncertain = false,
    this.onTap,
    this.trailing,
    this.countChip = false,
    this.leading,
  });

  final String? photoFileName;
  final String speciesName;
  final String? subtitle;
  final int? count;
  final bool uncertain;
  final VoidCallback? onTap;
  final Widget? trailing;
  final bool countChip;
  final Widget? leading;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final photoStore = ref.watch(photoStoreProvider);
    final photo = photoFileName == null
        ? null
        : photoStore.permanentFile(photoFileName!);
    return Material(
      color: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(16)),
        side: BorderSide(color: AppColors.line),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Row(
            spacing: 12,
            children: [
              leading ?? _FindThumb(photo: photo),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 4,
                  children: [
                    Text(
                      speciesName,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 17.5,
                        fontWeight: FontWeight.w800,
                        color: AppColors.ink,
                      ),
                    ),
                    if (subtitle case final subtitle?)
                      Text(
                        subtitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: AppColors.muted,
                        ),
                      ),
                    if (uncertain) const UncertainChip(),
                  ],
                ),
              ),
              if (countChip && count != null) CountChip(count: count!),
              ?trailing,
            ],
          ),
        ),
      ),
    );
  }
}

class _FindThumb extends StatelessWidget {
  const _FindThumb({this.photo});

  final File? photo;

  @override
  Widget build(BuildContext context) {
    if (photo != null) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: Image.file(
          photo!,
          width: 56,
          height: 56,
          fit: BoxFit.cover,
          cacheWidth: (56 * MediaQuery.devicePixelRatioOf(context)).round(),
        ),
      );
    }
    return Container(
      width: 56,
      height: 56,
      decoration: const BoxDecoration(
        color: AppColors.surfaceAlt,
        borderRadius: BorderRadius.all(Radius.circular(10)),
      ),
      child: const Center(
        child: ShroomIcon('mushroom', size: 24, color: AppColors.muted),
      ),
    );
  }
}
