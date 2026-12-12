import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../data/catalog/catalog_favorites_repository.dart';
import '../../l10n/app_localizations.dart';

class CatalogFavoriteButton extends ConsumerStatefulWidget {
  const CatalogFavoriteButton({
    super.key,
    required this.speciesId,
    required this.speciesName,
  });

  final String speciesId;
  final String speciesName;

  @override
  ConsumerState<CatalogFavoriteButton> createState() =>
      _CatalogFavoriteButtonState();
}

class _CatalogFavoriteButtonState extends ConsumerState<CatalogFavoriteButton> {
  bool _saving = false;

  Future<void> _toggle() async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      await ref
          .read(catalogFavoritesRepositoryProvider)
          .toggle(widget.speciesId);
    } on Exception {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              AppLocalizations.of(context).catalogueFavoriteSaveError,
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final favorites = ref.watch(catalogFavoriteIdsProvider);
    final errored = favorites is AsyncError;
    final selected =
        !errored && (favorites.value?.contains(widget.speciesId) ?? false);
    final loading = !errored && !favorites.hasValue;
    return IconButton(
      tooltip: selected
          ? l10n.catalogueRemoveFavorite(widget.speciesName)
          : l10n.catalogueAddFavorite(widget.speciesName),
      isSelected: selected,
      color: selected ? AppColors.ocreInk : AppColors.muted,
      icon: const Icon(Icons.star_outline_rounded),
      selectedIcon: const Icon(Icons.star_rounded),
      onPressed: _saving || loading ? null : _toggle,
    );
  }
}
