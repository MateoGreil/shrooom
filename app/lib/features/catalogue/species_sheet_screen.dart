import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_widget_from_html_core/flutter_widget_from_html_core.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../data/catalog/catalog_model.dart';
import '../../data/catalog/catalog_repository.dart';
import '../../data/catalog/catalog_search.dart';
import '../../l10n/app_localizations.dart';
import '../../shared/widgets/shroom_back_button.dart';
import '../../shared/widgets/shroom_icon.dart';
import '../species/species_screen.dart';
import 'catalog_favorite_button.dart';
import 'edibility_presentation.dart';

class SpeciesSheetScreen extends ConsumerWidget {
  const SpeciesSheetScreen({super.key, required this.id});

  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sheet = ref.watch(speciesSheetProvider(id));
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: switch (sheet) {
          AsyncData(:final value) => _SheetView(
            sheet: value,
            hasHarvests:
                ref.watch(speciesFindsProvider(id)).value?.isNotEmpty ?? false,
          ),
          AsyncError() => const _Failure(),
          _ => const Center(
            child: CircularProgressIndicator(color: AppColors.forest),
          ),
        },
      ),
    );
  }
}

class _Failure extends StatelessWidget {
  const _Failure();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.all(AppSpacing.screenHorizontal),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [ShroomBackButton(), SizedBox(height: 15), _MessageText()],
      ),
    );
  }
}

class _MessageText extends StatelessWidget {
  const _MessageText();

  @override
  Widget build(BuildContext context) {
    return Text(
      AppLocalizations.of(context).sheetLoadError,
      style: const TextStyle(
        fontSize: 14.5,
        fontWeight: FontWeight.w400,
        color: AppColors.muted,
        height: 1.5,
      ),
    );
  }
}

class _SheetView extends StatefulWidget {
  const _SheetView({required this.sheet, required this.hasHarvests});

  final SpeciesSheet sheet;
  final bool hasHarvests;

  @override
  State<_SheetView> createState() => _SheetViewState();
}

class _SheetViewState extends State<_SheetView> {
  final _referencesController = ExpansibleController();
  final _referencesKey = GlobalKey();

  @override
  void dispose() {
    _referencesController.dispose();
    super.dispose();
  }

  Future<void> _revealReferences() async {
    _referencesController.expand();
    final context = _referencesKey.currentContext;
    if (context == null) return;
    await Scrollable.ensureVisible(
      context,
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final sheet = widget.sheet;
    final hasHarvests = widget.hasHarvests;
    final l10n = AppLocalizations.of(context);
    final scientificName = [
      sheet.scientificName,
      sheet.scientificNameAuthorship,
    ].nonNulls.join(' ');
    final hasReferences =
        (sheet.formattedTexts['references']?.trim() ?? '').isNotEmpty ||
        sheet.texts['references'] != null;
    final citeNote = hasReferences && sheet.frenchWikipedia != null
        ? _revealReferences
        : null;
    final sections = <_TextSection>[];
    for (final role in SpeciesSheet.textRoles) {
      final html = sheet.formattedTexts[role]?.trim() ?? '';
      final text = sheet.texts[role];
      if (html.isNotEmpty || text != null) {
        sections.add(
          _TextSection(
            key: role == 'references' ? _referencesKey : null,
            title: _roleTitle(l10n, role),
            html: html,
            text: text,
            collapsible: role == 'references',
            expansionController: role == 'references'
                ? _referencesController
                : null,
            articleUrl: sheet.frenchWikipedia?.url,
            onCiteNote: citeNote,
          ),
        );
      }
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screenHorizontal,
        8,
        AppSpacing.screenHorizontal,
        30,
      ),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const ShroomBackButton(),
            CatalogFavoriteButton(
              speciesId: sheet.id,
              speciesName: sheet.displayName,
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          sheet.displayName,
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        if (scientificName != sheet.displayName) ...[
          const SizedBox(height: 4),
          Text(
            scientificName,
            style: const TextStyle(
              fontSize: 15,
              fontStyle: FontStyle.italic,
              color: AppColors.muted,
            ),
          ),
        ],
        const SizedBox(height: 15),
        _EdibilityBanner(edibility: sheet.edibility),
        const SizedBox(height: 10),
        Text(
          l10n.sheetSafetyWarning,
          style: const TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w600,
            color: AppColors.muted,
            height: 1.45,
          ),
        ),
        const SizedBox(height: 14),
        _PhotoGallery(key: ObjectKey(sheet.photos), photos: sheet.photos),
        const SizedBox(height: 14),
        if (hasHarvests) ...[
          OutlinedButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => SpeciesScreen(
                  speciesId: sheet.id,
                  speciesName: sheet.displayName,
                ),
              ),
            ),
            child: Text(l10n.sheetMyHarvests),
          ),
          const SizedBox(height: 14),
        ],
        _FactsCard(sheet: sheet),
        for (final section in sections) ...[
          const SizedBox(height: 14),
          section,
        ],
        const SizedBox(height: 14),
        _SourcesCard(sheet: sheet),
      ],
    );
  }
}

String? _roleTitle(AppLocalizations l10n, String role) => switch (role) {
  'description' => l10n.sheetDescription,
  'habitat' => l10n.sheetHabitat,
  'edibility' => l10n.sheetEdibility,
  'lookalikes' => l10n.sheetLookalikes,
  'references' => l10n.sheetReferences,
  _ => null,
};

Uri? _webUri(String url) {
  final uri = Uri.tryParse(url);
  if (uri == null ||
      !(uri.isScheme('http') || uri.isScheme('https')) ||
      uri.host.isEmpty) {
    return null;
  }
  return uri;
}

Future<void> _openLink(BuildContext context, String url) async {
  final uri = _webUri(url);
  final opened =
      uri != null && await launchUrl(uri, mode: LaunchMode.externalApplication);
  if (opened || !context.mounted) return;
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text(AppLocalizations.of(context).sheetLinkError)),
  );
}

class _PhotoGallery extends StatefulWidget {
  const _PhotoGallery({super.key, required this.photos});

  final List<PhotoCredit> photos;

  @override
  State<_PhotoGallery> createState() => _PhotoGalleryState();
}

class _PhotoGalleryState extends State<_PhotoGallery>
    with AutomaticKeepAliveClientMixin<_PhotoGallery> {
  final _controller = PageController(keepPage: false);
  var _index = 0;

  @override
  bool get wantKeepAlive => true;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _goTo(int index) {
    _controller.animateToPage(
      index,
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final photos = widget.photos;
    if (photos.isEmpty) return const _MissingPhoto();

    final l10n = AppLocalizations.of(context);
    final current = photos[_index];
    final hasMultiple = photos.length > 1;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 6,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.lg),
          child: ColoredBox(
            color: AppColors.surfaceAlt,
            child: SizedBox(
              width: double.infinity,
              height: 250,
              child: hasMultiple
                  ? PageView.builder(
                      controller: _controller,
                      itemCount: photos.length,
                      onPageChanged: (index) => setState(() => _index = index),
                      itemBuilder: (_, index) =>
                          _SheetPhoto(photo: photos[index]),
                    )
                  : _SheetPhoto(photo: current),
            ),
          ),
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          spacing: 8,
          children: [
            if (hasMultiple)
              IconButton(
                tooltip: l10n.sheetPhotoPrevious,
                color: AppColors.forest,
                onPressed: _index == 0 ? null : () => _goTo(_index - 1),
                icon: const Icon(Icons.chevron_left),
              ),
            Flexible(
              child: Semantics(
                liveRegion: hasMultiple,
                child: Text(
                  l10n.sheetPhotoCount(_index + 1, photos.length),
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            ),
            if (hasMultiple)
              IconButton(
                tooltip: l10n.sheetPhotoNext,
                color: AppColors.forest,
                onPressed: _index == photos.length - 1
                    ? null
                    : () => _goTo(_index + 1),
                icon: const Icon(Icons.chevron_right),
              ),
          ],
        ),
        _LinkLine(
          text: l10n.sheetPhotoCredit(
            current.author,
            current.license,
            current.modified ? 'yes' : 'no',
          ),
          url: current.source,
        ),
      ],
    );
  }
}

class _SheetPhoto extends StatelessWidget {
  const _SheetPhoto({required this.photo});

  final PhotoCredit photo;

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      '${AssetCatalogRepository.assetRoot}/${photo.file}',
      fit: BoxFit.contain,
      excludeFromSemantics: true,
      errorBuilder: (_, _, _) => const _MissingPhoto(),
    );
  }
}

class _MissingPhoto extends StatelessWidget {
  const _MissingPhoto();

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: AppLocalizations.of(context).sheetPhotoMissing,
      child: Container(
        height: 180,
        decoration: const BoxDecoration(
          color: AppColors.surfaceAlt,
          borderRadius: BorderRadius.all(Radius.circular(AppRadius.lg)),
        ),
        child: const Center(
          child: ShroomIcon('mushroom-large', size: 48, color: AppColors.muted),
        ),
      ),
    );
  }
}

class _LinkLine extends StatelessWidget {
  const _LinkLine({required this.text, required this.url});

  final String text;
  final String url;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      link: true,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: InkWell(
          onTap: () => _openLink(context, url),
          child: Center(
            child: Text(
              text,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.muted,
                height: 1.4,
                decoration: TextDecoration.underline,
                decorationColor: AppColors.lineStrong,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _EdibilityBanner extends StatelessWidget {
  const _EdibilityBanner({required this.edibility});

  final SpeciesEdibility edibility;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final style = edibilityBannerStyle(edibility.value);
    final explanation = edibilityExplanation(l10n, edibility);
    final flags = edibilityFlagLabels(l10n, [
      for (final flag in edibility.flags)
        if (flag != 'choice' || edibility.value == CatalogEdibility.edible)
          flag,
    ]);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: style.background,
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 5,
        children: [
          Text(
            edibilityLabel(l10n, edibility.value).toUpperCase(),
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.6,
              color: style.foreground,
            ),
          ),
          if (flags.isNotEmpty)
            Text(
              flags.join(' · '),
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: style.foreground,
              ),
            ),
          if (explanation != null)
            Text(
              explanation,
              style: TextStyle(
                fontSize: 14.5,
                fontWeight: FontWeight.w600,
                color: style.foreground,
                height: 1.4,
              ),
            ),
        ],
      ),
    );
  }
}

class _FactsCard extends StatelessWidget {
  const _FactsCard({required this.sheet});

  final SpeciesSheet sheet;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final season = sheet.season;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 10,
          children: [
            _FactLabel(l10n.sheetSeason),
            if (season == null)
              Text(
                l10n.sheetSeasonUnknown,
                style: Theme.of(context).textTheme.bodyMedium,
              )
            else ...[
              _SeasonStrip(months: season.months),
              Text(
                _seasonSummary(context, season),
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
            if (sheet.ecology.isNotEmpty) ...[
              const SizedBox(height: 6),
              _FactLabel(l10n.sheetEcology),
              Text(
                [
                  for (final ecology in sheet.ecology)
                    ecologyLabel(l10n, ecology),
                ].join(' · '),
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

String _seasonSummary(BuildContext context, SeasonInfo season) {
  final l10n = AppLocalizations.of(context);
  final names = [
    for (var month = 1; month <= 12; month++)
      DateFormat.MMMM(l10n.localeName).format(DateTime(2024, month)),
  ];
  final ranges = [
    for (final (from, to) in seasonRanges(season.months))
      from == to
          ? names[from - 1]
          : l10n.sheetSeasonRange(names[from - 1], names[to - 1]),
  ];
  final total = NumberFormat.decimalPattern(l10n.localeName)
      .format(season.observations);
  final region = season.region == 'Europe'
      ? l10n.sheetSeasonRegionEurope
      : l10n.sheetSeasonRegionWorld;
  return '${ranges.join(', ')} · ${l10n.sheetSeasonSource(total, region)}';
}

class _FactLabel extends StatelessWidget {
  const _FactLabel(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Text(
      label.toUpperCase(),
      style: const TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w800,
        letterSpacing: 0.6,
        color: AppColors.muted,
      ),
    );
  }
}

class _SeasonStrip extends StatelessWidget {
  const _SeasonStrip({required this.months});

  final List<int> months;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return ExcludeSemantics(
      child: Row(
        spacing: 3,
        children: [
          for (var month = 1; month <= 12; month++)
            Expanded(
              child: Container(
                height: 30,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: months.contains(month)
                      ? AppColors.forest
                      : AppColors.surfaceAlt,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  DateFormat.MMM(l10n.localeName)
                      .format(DateTime(2024, month))
                      .substring(0, 1)
                      .toUpperCase(),
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: months.contains(month)
                        ? AppColors.onForest
                        : AppColors.muted,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _TextSection extends StatelessWidget {
  const _TextSection({
    super.key,
    required this.html,
    required this.text,
    required this.title,
    this.collapsible = false,
    this.expansionController,
    this.articleUrl,
    this.onCiteNote,
  });

  final String html;
  final String? text;
  final String? title;
  final bool collapsible;
  final ExpansibleController? expansionController;
  final String? articleUrl;
  final Future<void> Function()? onCiteNote;

  bool _isCiteNote(String url) {
    final article = articleUrl;
    return article != null && url.startsWith('$article#cite_note');
  }

  static const _titleStyle = TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.w800,
    color: AppColors.ink,
  );

  List<Widget> _body(BuildContext context) {
    final theme = Theme.of(context);
    return [
      if (html.isNotEmpty)
        HtmlWidget(
          html,
          textStyle: theme.textTheme.bodyMedium,
          factoryBuilder: _SheetHtmlFactory.new,
          customStylesBuilder: (element) => switch (element.localName) {
            'table' => const {'border-collapse': 'collapse'},
            'th' || 'td' => const {
              'border': '1px solid currentcolor',
              'padding': '4px 6px',
            },
            _ => null,
          },
          customWidgetBuilder: (element) => switch (element.localName) {
            'audio' ||
            'embed' ||
            'iframe' ||
            'object' ||
            'picture' ||
            'svg' ||
            'video' => const InlineCustomWidget(child: SizedBox.shrink()),
            _ => null,
          },
          onTapUrl: (url) async {
            final citeNote = onCiteNote;
            if (_isCiteNote(url) && citeNote != null) {
              await citeNote();
              return true;
            }
            await _openLink(context, url);
            return true;
          },
        )
      else if (text case final plainText?)
        for (final line in plainText.split('\n'))
          if (line.trim().isNotEmpty)
            Text(line.trim(), style: theme.textTheme.bodyMedium),
    ];
  }

  @override
  Widget build(BuildContext context) {
    if (collapsible) {
      return Card(
        child: ExpansionTile(
          controller: expansionController,
          shape: const Border(),
          collapsedShape: const Border(),
          tilePadding: const EdgeInsets.fromLTRB(16, 4, 12, 4),
          childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          expandedCrossAxisAlignment: CrossAxisAlignment.start,
          title: Text(title ?? '', style: _titleStyle),
          children: _body(context),
        ),
      );
    }
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 8,
          children: [
            if (title != null) Text(title!, style: _titleStyle),
            ..._body(context),
          ],
        ),
      ),
    );
  }
}

class _SheetHtmlFactory extends WidgetFactory {
  @override
  void parse(BuildTree tree) {
    final element = tree.element;
    if (element.attributes['href'] case final href?
        when element.localName == 'a' && _webUri(href) == null) {
      element.attributes.remove('href');
    }
    super.parse(tree);
  }

  @override
  Widget? buildImage(BuildTree tree, ImageMetadata data) => null;

  @override
  DecorationImage? buildDecorationImage(
    BuildTree tree,
    String? url, {
    AlignmentGeometry alignment = Alignment.topLeft,
    BoxFit fit = BoxFit.scaleDown,
    ImageRepeat repeat = ImageRepeat.noRepeat,
  }) => null;
}

class _SourcesCard extends StatelessWidget {
  const _SourcesCard({required this.sheet});

  final SpeciesSheet sheet;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textSource = sheet.frenchWikipedia;
    final edibilitySources = <String, String>{};
    for (final vote in sheet.edibility.votes) {
      final label = switch (vote.source) {
        'mnhn' => l10n.sheetEdibilitySourceMnhn,
        'ars-normandie' => l10n.sheetEdibilitySourceArs,
        'wikidata:P789' => l10n.sheetEdibilitySourceWikidata,
        _ => null,
      };
      final url = vote.sourceUrl;
      if (label != null && url != null) edibilitySources[label] = url;
    }
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 10,
          children: [
            Text(
              l10n.sheetSources,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: AppColors.ink,
              ),
            ),
            if (textSource != null)
              _SourceLine(
                text: '${l10n.sheetSourceTexts} — « ${textSource.title} »',
                url: textSource.url,
              )
            else
              Text(
                l10n.sheetSourceTexts,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            for (final source in edibilitySources.entries)
              _SourceLine(text: source.key, url: source.value),
            Text(
              l10n.sheetSourceNames,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}

class _SourceLine extends StatelessWidget {
  const _SourceLine({required this.text, required this.url});

  final String text;
  final String url;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      link: true,
      child: InkWell(
        onTap: () => _openLink(context, url),
        borderRadius: BorderRadius.circular(6),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 2),
          child: Row(
            spacing: 6,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(text, style: Theme.of(context).textTheme.bodySmall),
              ),
              const Padding(
                padding: EdgeInsets.only(top: 2),
                child: ShroomIcon(
                  'chevron-right',
                  size: 16,
                  color: AppColors.muted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
