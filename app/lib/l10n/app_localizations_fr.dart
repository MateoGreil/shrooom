// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for French (`fr`).
class AppLocalizationsFr extends AppLocalizations {
  AppLocalizationsFr([String locale = 'fr']) : super(locale);

  @override
  String get appTitle => 'Shrooom';

  @override
  String get tabHome => 'Accueil';

  @override
  String get tabMushrooms => 'Champignons';

  @override
  String get tabMap => 'Carte';

  @override
  String mushroomCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count champignons',
      one: '1 champignon',
    );
    return '$_temp0';
  }

  @override
  String speciesCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count espèces',
      one: '1 espèce',
    );
    return '$_temp0';
  }

  @override
  String get actionCancel => 'Annuler';

  @override
  String get actionContinue => 'Continuer';

  @override
  String get semanticsRecenter => 'Recentrer sur ma position';

  @override
  String get semanticsAddPhoto => 'Ajouter une photo';

  @override
  String get semanticsRemovePhoto => 'Retirer cette photo';

  @override
  String get semanticsAddPhotoToFind => 'Ajouter une photo à cette récolte';

  @override
  String get semanticsPlusOne => 'Un champignon de plus';

  @override
  String get semanticsSeeFindOnMap => 'Voir cette récolte sur la carte';

  @override
  String get homeGreeting => 'Bonjour';

  @override
  String get homeTodaySection => 'Aujourd\'hui';

  @override
  String get homeRecord => 'Enregistrer un champignon';

  @override
  String get homeEmptyToday =>
      'Aucune récolte aujourd’hui — partez vous promener !';

  @override
  String get findsTitle => 'Mes champignons';

  @override
  String get findsBySpecies => 'Espèces';

  @override
  String get findsByDate => 'Récoltes';

  @override
  String get findsUncertainChip => 'Peut-être ?';

  @override
  String get speciesSeeAllFinds => 'Voir ces récoltes sur la carte';

  @override
  String get recordStepPhoto => 'Photo';

  @override
  String get recordStepSpecies => 'Espèce';

  @override
  String get recordStepLocation => 'Lieu';

  @override
  String get recordStep1Title => 'Ajoutez des photos';

  @override
  String recordStep1Subtitle(int max) {
    return 'Optionnelles — jusqu’à $max photos, prises ou choisies dans la galerie : une par champignon, ou plusieurs angles.';
  }

  @override
  String get recordTakePhoto => 'Prendre une photo';

  @override
  String get recordPickFromGallery => 'Choisir dans la galerie';

  @override
  String get recordStep2Title => 'Quelle espèce avez-vous trouvée ?';

  @override
  String get recordStep2Subtitle => 'Sélectionnez une espèce du catalogue.';

  @override
  String get recordSelectSpecies => 'Choisir une espèce';

  @override
  String get recordNotSure => 'Identification à vérifier';

  @override
  String get recordNotSureHelp =>
      'Le champignon sera marqué « à vérifier » dans votre journal.';

  @override
  String get recordQuantity => 'Combien de champignons ?';

  @override
  String get recordStep3Title => 'Où l\'avez-vous trouvée ?';

  @override
  String get recordStep3PinSubtitle =>
      'Optionnelle — le pin est pré-rempli : lieu de la photo, ou votre position actuelle. Déplacez-le pour ajuster, ou passez cette étape pour enregistrer sans lieu.';

  @override
  String get recordStep3CircleSubtitle =>
      'Un cercle autour du point, de la taille que vous voulez — glissez la poignée pour ajuster le rayon.';

  @override
  String get recordStep3PolygonSubtitle =>
      'Placez des points sur la carte — ils sont reliés automatiquement pour délimiter la zone.';

  @override
  String get recordPhotoPinSubtitle =>
      'Les positions des photos sont affichées. Touchez un point pour le retirer, ou la carte pour en ajouter un.';

  @override
  String get recordPhotoCircleSubtitle =>
      'Le plus petit cercle contenant toutes les positions des photos est calculé automatiquement.';

  @override
  String get recordPhotoPolygonSubtitle =>
      'Les positions des photos sont reliées par leur enveloppe convexe ; les points intérieurs sont ignorés.';

  @override
  String recordPhotoPointCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count points utilisés',
      one: '1 point utilisé',
    );
    return '$_temp0';
  }

  @override
  String get recordPhotoPolygonHint =>
      'Il faut au moins 3 points non alignés pour former une zone.';

  @override
  String get semanticsRemoveLocationPoint => 'Retirer ce point du lieu';

  @override
  String get locationModePin => 'Repère';

  @override
  String get locationModeCircle => 'Cercle';

  @override
  String get locationModePolygon => 'Zone';

  @override
  String get recordSkipLocation => 'Passer cette étape';

  @override
  String get recordNoLocationNote =>
      'Sans lieu, le champignon sera enregistré dans votre journal, mais n’apparaîtra pas sur la carte.';

  @override
  String get recordSave => 'Enregistrer le champignon';

  @override
  String get recordSaveError =>
      'Impossible d\'enregistrer le champignon. Réessayez.';

  @override
  String get recordNoLocationYet => 'Pas encore de lieu';

  @override
  String get recordLocationUnavailable =>
      'Position indisponible — touchez la carte pour placer le pin.';

  @override
  String get recordPolygonHint => 'Touchez la carte pour ajouter des points';

  @override
  String recordCoordinates(
    Object lat,
    Object latRef,
    Object lng,
    Object lngRef,
  ) {
    return '$lat° $latRef · $lng° $lngRef';
  }

  @override
  String get compassNorth => 'N';

  @override
  String get compassSouth => 'S';

  @override
  String get compassEast => 'E';

  @override
  String get compassWest => 'O';

  @override
  String get semanticsClearSearch => 'Effacer la recherche';

  @override
  String get semanticsUndoPoint => 'Retirer le dernier point';

  @override
  String get semanticsQuantityDecrease => 'Un de moins';

  @override
  String get semanticsQuantityIncrease => 'Un de plus';

  @override
  String get mapSearchHint => 'Rechercher une espèce…';

  @override
  String get mapFilterSpots => 'Filtrer les spots';

  @override
  String get mapRemoveFilter => 'Retirer le filtre';

  @override
  String get mapFilterBySpecies => 'Filtrer par espèce';

  @override
  String get mapFilterByStatus => 'Filtrer par statut';

  @override
  String get mapFilterAll => 'Toutes';

  @override
  String get actionEdit => 'Modifier';

  @override
  String get harvestEditTitle => 'Modifier la récolte';

  @override
  String get actionSave => 'Enregistrer';

  @override
  String get harvestDelete => 'Supprimer la récolte';

  @override
  String get harvestDeleteConfirm =>
      'Supprimer cette récolte ? Cette action est définitive.';

  @override
  String get harvestQuantity => 'Quantité';

  @override
  String get harvestSpeciesLabel => 'Espèce';

  @override
  String get harvestUncertainLabel => 'Identification à vérifier';

  @override
  String get harvestNoLocation => 'Aucune localisation';

  @override
  String get harvestAddPhoto => 'Ajouter une photo';

  @override
  String harvestQuantityValue(int quantity) {
    return '×$quantity';
  }

  @override
  String get mapAttribution => '© Contributeurs OpenStreetMap';

  @override
  String get speciesNoHarvests => 'Pas encore de récolte de cette espèce.';

  @override
  String get spotPageTitle => 'Spot';

  @override
  String spotLabelWithSpecies(String spot, String species) {
    return '$spot ($species)';
  }

  @override
  String get spotHarvests => 'Récoltes';

  @override
  String get spotNearby => 'Spots proches';

  @override
  String get spotRenameLabel => 'Nom du spot';

  @override
  String get spotEditTitle => 'Modifier le spot';

  @override
  String get spotDelete => 'Supprimer le spot';

  @override
  String get spotDeleteConfirm =>
      'Voulez-vous vraiment supprimer ce spot ? Ses récoltes conserveront leur position et resteront dans le journal.';

  @override
  String get spotShapeLabel => 'Zone du spot';

  @override
  String get spotShapeSubtitle =>
      'Choisissez la forme du spot — repère, cercle ou zone — puis ajustez-la sur la carte. Elle remplace la forme actuelle.';

  @override
  String get spotShapeReplaceTitle => 'Remplacer la forme ?';

  @override
  String get spotShapeReplaceConfirm =>
      'Ce spot regroupe plusieurs parties. La nouvelle forme remplacera l’ensemble.';

  @override
  String get spotShapeReplaceAction => 'Remplacer';

  @override
  String get spotShapeSaveError =>
      'Impossible d\'enregistrer le spot. Réessayez.';

  @override
  String get harvestDateLabel => 'Date et heure';

  @override
  String get editRemoveLocation => 'Retirer le lieu';

  @override
  String get editRemoveLocationConfirm =>
      'Retirer la position de cette récolte ? Elle restera dans le journal.';

  @override
  String recordPolygonNeedsMore(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Encore $count points pour fermer la zone',
      one: 'Encore 1 point pour fermer la zone',
    );
    return '$_temp0';
  }

  @override
  String get actionBack => 'Retour';

  @override
  String get recordDiscardTitle => 'Abandonner cet enregistrement ?';

  @override
  String get recordDiscardConfirm =>
      'Les photos, l’espèce et le lieu saisis jusqu\'ici seront perdus.';

  @override
  String get recordDiscardAction => 'Abandonner';

  @override
  String get recordSaved => 'Récolte enregistrée';

  @override
  String get editLocationSubtitle =>
      'Placez le repère là où vous avez trouvé ce champignon. La zone du spot se modifie depuis la page du spot.';

  @override
  String locationRadius(int meters) {
    return 'Rayon : $meters m';
  }

  @override
  String get mapLocationUnavailable =>
      'Votre position n\'est pas encore disponible. Vérifiez que la localisation est activée pour Shrooom.';

  @override
  String get photoPickError =>
      'La photo n’a pas pu être utilisée. Vérifiez que Shrooom peut accéder à l’appareil photo et à la photothèque.';

  @override
  String get mapSearchNoResult => 'Aucune espèce correspondante';

  @override
  String get journalEmpty =>
      'Pas encore de récolte. Enregistrez votre première trouvaille depuis l’accueil !';

  @override
  String get catalogueLoading => 'Chargement du catalogue…';

  @override
  String get catalogueSearchHint => 'Rechercher un nom…';

  @override
  String get catalogueFilterAll => 'Toutes';

  @override
  String get catalogueFilterInSeason => 'De saison';

  @override
  String get catalogueFilterFavorites => 'Favoris';

  @override
  String catalogueAddFavorite(String species) {
    return 'Ajouter $species aux favoris';
  }

  @override
  String catalogueViewSheet(String species) {
    return 'Voir la fiche de $species';
  }

  @override
  String catalogueRemoveFavorite(String species) {
    return 'Retirer $species des favoris';
  }

  @override
  String get catalogueFavoriteSaveError =>
      'Impossible de modifier les favoris. Réessayez.';

  @override
  String get catalogueFavoritesEmpty =>
      'Aucun favori pour le moment. Touchez l’étoile d’une espèce pour l’ajouter.';

  @override
  String get catalogueEmpty => 'Aucune espèce ne correspond à la recherche.';

  @override
  String get catalogueLoadError => 'Le catalogue n’a pas pu être chargé.';

  @override
  String get catalogueRetry => 'Réessayer';

  @override
  String get edibilityEdible => 'Comestible';

  @override
  String get edibilityPoisonous => 'Toxique';

  @override
  String get edibilityDeadly => 'Mortel';

  @override
  String get edibilityDisputed => 'Discuté';

  @override
  String get edibilityUnknown => 'Non renseigné';

  @override
  String get edibilityDisputedExplain =>
      'Les sources ne s’accordent pas sur la comestibilité. Ne vous fiez pas à cette fiche pour décider de la consommer.';

  @override
  String get edibilityDeadlyConflictExplain =>
      'Les sources divergent, mais le risque mortel est signalé. Ne pas consommer.';

  @override
  String get edibilityToxicConflictExplain =>
      'Les sources divergent, mais une toxicité est signalée. Ne pas consommer.';

  @override
  String get edibilityUnknownExplain =>
      'Les sources ne permettent pas de confirmer la comestibilité. Ne vous fiez pas à cette fiche pour décider de la consommer.';

  @override
  String get edibilityFlagChoice => 'Comestible recherché selon les sources';

  @override
  String get edibilityFlagRequiresCooking =>
      'Consommation crue déconseillée par les sources';

  @override
  String get edibilityFlagCaution => 'Précautions signalées par les sources';

  @override
  String get edibilityFlagAllergenic => 'Peut provoquer des allergies';

  @override
  String get sheetSeason => 'Saison';

  @override
  String get sheetSeasonUnknown => 'Saison non renseignée';

  @override
  String sheetSeasonRange(String from, String to) {
    return '$from à $to';
  }

  @override
  String sheetSeasonSource(String count, String region) {
    return 'D’après $count observations ($region)';
  }

  @override
  String get sheetSeasonRegionEurope => 'Europe';

  @override
  String get sheetSeasonRegionWorld => 'monde entier';

  @override
  String get sheetEcology => 'Écologie';

  @override
  String get sheetEcologyMycorrhizal => 'Mycorhizien';

  @override
  String get sheetEcologySaprotrophic => 'Saprotrophe';

  @override
  String get sheetEcologyParasitic => 'Parasite';

  @override
  String get sheetDescription => 'Description';

  @override
  String get sheetHabitat => 'Habitat et répartition';

  @override
  String get sheetEdibility => 'Comestibilité et toxicité';

  @override
  String get sheetLookalikes => 'Espèces de confusion';

  @override
  String get sheetReferences => 'Références';

  @override
  String get sheetMyHarvests => 'Mes récoltes de cette espèce';

  @override
  String get sheetSafetyWarning =>
      'Ne décidez pas de consommer un champignon à partir de cette fiche ou de ses photos. En cas de doute, faites contrôler votre récolte par un spécialiste.';

  @override
  String get sheetSources => 'Sources et crédits';

  @override
  String get sheetSourceTexts =>
      'Textes adaptés de Wikipédia en français (CC BY-SA 4.0)';

  @override
  String get sheetEdibilitySourceMnhn =>
      'Risque d’intoxication : Muséum national d’Histoire naturelle';

  @override
  String get sheetEdibilitySourceArs => 'Risque d’intoxication : ARS Normandie';

  @override
  String get sheetEdibilitySourceWikidata =>
      'Comestibilité : références Wikidata';

  @override
  String get sheetSourceNames =>
      'Noms : TAXREF (MNHN, CC BY 4.0), Wikidata (CC0) et Wikipédia. Observations : GBIF.';

  @override
  String sheetPhotoCount(int current, int total) {
    return 'Photo $current sur $total';
  }

  @override
  String get sheetPhotoPrevious => 'Photo précédente';

  @override
  String get sheetPhotoNext => 'Photo suivante';

  @override
  String get sheetPhotoMissing => 'Aucune photo disponible';

  @override
  String sheetPhotoCredit(String author, String license, String modified) {
    String _temp0 = intl.Intl.selectLogic(modified, {
      'yes': ' (redimensionnée)',
      'other': '',
    });
    return 'Photo : $author · $license · Wikimedia Commons$_temp0';
  }

  @override
  String sheetSourceEntry(String source, String title) {
    return '$source — « $title »';
  }

  @override
  String sheetSeasonSummary(String months, String source) {
    return '$months · $source';
  }

  @override
  String get sheetListSeparator => ' · ';

  @override
  String get sheetSeasonRangeSeparator => ', ';

  @override
  String get mapNoMatch => 'Aucun spot ne correspond aux filtres.';

  @override
  String get mapGroupTitle => 'À cet endroit';

  @override
  String semanticsMapGroup(int count) {
    return 'Groupe de $count repères';
  }

  @override
  String get sheetLinkError => 'Impossible d’ouvrir le lien.';

  @override
  String get sheetLoadError => 'Cette fiche n’a pas pu être chargée.';

  @override
  String get dataTitle => 'Données';

  @override
  String get semanticsOpenData => 'Ouvrir les données et les sauvegardes';

  @override
  String get backupExportTitle => 'Sauvegarder';

  @override
  String get backupExportDescription =>
      'Crée un fichier avec vos récoltes, vos spots, vos favoris et vos photos. Vous pourrez l’importer sur un autre appareil.';

  @override
  String get backupExportAction => 'Exporter une sauvegarde';

  @override
  String get backupPickerExportTitle => 'Enregistrer la sauvegarde';

  @override
  String get backupExportSuccess => 'Sauvegarde enregistrée.';

  @override
  String get backupExportError => 'La sauvegarde a échoué. Réessayez.';

  @override
  String get backupImportTitle => 'Restaurer';

  @override
  String get backupImportDescription =>
      'Ajoute le contenu d’une sauvegarde aux données de cet appareil. Les éléments identiques sont ignorés et vos données existantes ne sont pas écrasées.';

  @override
  String get backupImportAction => 'Importer une sauvegarde';

  @override
  String get backupPickerImportTitle => 'Choisir une sauvegarde';

  @override
  String get backupImportConfirmTitle => 'Importer cette sauvegarde ?';

  @override
  String get backupImportConfirmMessage =>
      'Les nouvelles données seront ajoutées à celles de cet appareil. Les données existantes seront conservées.';

  @override
  String get backupImportConfirmAction => 'Importer';

  @override
  String get backupImportSuccess => 'Import terminé.';

  @override
  String get backupImportInvalid =>
      'Ce fichier n’est pas une sauvegarde Shrooom valide.';

  @override
  String get backupImportError => 'L’import a échoué. Réessayez.';

  @override
  String get pageSpeciesSheet => 'Fiche espèce';

  @override
  String get pageSpeciesHarvests => 'Mes récoltes';

  @override
  String get pageHarvest => 'Récolte';

  @override
  String get linkSpeciesSheet => 'Fiche de l’espèce';

  @override
  String get linkSpot => 'Spot';

  @override
  String get harvestPosition => 'Position de la récolte';

  @override
  String get spotEditZone => 'Modifier la zone';

  @override
  String get spotSeeOnMap => 'Voir sur la carte';
}
