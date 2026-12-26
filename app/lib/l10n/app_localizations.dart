import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_fr.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[Locale('fr')];

  /// No description provided for @appTitle.
  ///
  /// In fr, this message translates to:
  /// **'Shrooom'**
  String get appTitle;

  /// No description provided for @tabHome.
  ///
  /// In fr, this message translates to:
  /// **'Accueil'**
  String get tabHome;

  /// No description provided for @tabMushrooms.
  ///
  /// In fr, this message translates to:
  /// **'Champignons'**
  String get tabMushrooms;

  /// No description provided for @tabMap.
  ///
  /// In fr, this message translates to:
  /// **'Carte'**
  String get tabMap;

  /// No description provided for @mushroomCount.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =1 {1 champignon} other {{count} champignons}}'**
  String mushroomCount(num count);

  /// No description provided for @speciesCount.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =1 {1 espèce} other {{count} espèces}}'**
  String speciesCount(num count);

  /// No description provided for @actionCancel.
  ///
  /// In fr, this message translates to:
  /// **'Annuler'**
  String get actionCancel;

  /// No description provided for @actionContinue.
  ///
  /// In fr, this message translates to:
  /// **'Continuer'**
  String get actionContinue;

  /// No description provided for @semanticsRecenter.
  ///
  /// In fr, this message translates to:
  /// **'Recentrer sur ma position'**
  String get semanticsRecenter;

  /// No description provided for @semanticsAddPhoto.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter une photo'**
  String get semanticsAddPhoto;

  /// No description provided for @semanticsRemovePhoto.
  ///
  /// In fr, this message translates to:
  /// **'Retirer cette photo'**
  String get semanticsRemovePhoto;

  /// No description provided for @semanticsAddPhotoToFind.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter une photo à cette récolte'**
  String get semanticsAddPhotoToFind;

  /// No description provided for @semanticsPlusOne.
  ///
  /// In fr, this message translates to:
  /// **'Un champignon de plus'**
  String get semanticsPlusOne;

  /// No description provided for @semanticsSeeFindOnMap.
  ///
  /// In fr, this message translates to:
  /// **'Voir cette récolte sur la carte'**
  String get semanticsSeeFindOnMap;

  /// No description provided for @homeGreeting.
  ///
  /// In fr, this message translates to:
  /// **'Bonjour'**
  String get homeGreeting;

  /// No description provided for @homeTodaySection.
  ///
  /// In fr, this message translates to:
  /// **'Aujourd\'hui'**
  String get homeTodaySection;

  /// No description provided for @homeRecord.
  ///
  /// In fr, this message translates to:
  /// **'Enregistrer un champignon'**
  String get homeRecord;

  /// No description provided for @homeEmptyToday.
  ///
  /// In fr, this message translates to:
  /// **'Aucune récolte aujourd’hui — partez vous promener !'**
  String get homeEmptyToday;

  /// No description provided for @findsTitle.
  ///
  /// In fr, this message translates to:
  /// **'Mes champignons'**
  String get findsTitle;

  /// No description provided for @findsBySpecies.
  ///
  /// In fr, this message translates to:
  /// **'Espèces'**
  String get findsBySpecies;

  /// No description provided for @findsByDate.
  ///
  /// In fr, this message translates to:
  /// **'Récoltes'**
  String get findsByDate;

  /// No description provided for @findsUncertainChip.
  ///
  /// In fr, this message translates to:
  /// **'Peut-être ?'**
  String get findsUncertainChip;

  /// No description provided for @speciesSeeAllFinds.
  ///
  /// In fr, this message translates to:
  /// **'Voir ces récoltes sur la carte'**
  String get speciesSeeAllFinds;

  /// No description provided for @recordStepPhoto.
  ///
  /// In fr, this message translates to:
  /// **'Photo'**
  String get recordStepPhoto;

  /// No description provided for @recordStepSpecies.
  ///
  /// In fr, this message translates to:
  /// **'Espèce'**
  String get recordStepSpecies;

  /// No description provided for @recordStepLocation.
  ///
  /// In fr, this message translates to:
  /// **'Lieu'**
  String get recordStepLocation;

  /// No description provided for @recordStep1Title.
  ///
  /// In fr, this message translates to:
  /// **'Ajoutez des photos'**
  String get recordStep1Title;

  /// No description provided for @recordStep1Subtitle.
  ///
  /// In fr, this message translates to:
  /// **'Optionnelles — jusqu’à {max} photos, prises ou choisies dans la galerie : une par champignon, ou plusieurs angles.'**
  String recordStep1Subtitle(int max);

  /// No description provided for @recordTakePhoto.
  ///
  /// In fr, this message translates to:
  /// **'Prendre une photo'**
  String get recordTakePhoto;

  /// No description provided for @recordPickFromGallery.
  ///
  /// In fr, this message translates to:
  /// **'Choisir dans la galerie'**
  String get recordPickFromGallery;

  /// No description provided for @recordStep2Title.
  ///
  /// In fr, this message translates to:
  /// **'Quelle espèce avez-vous trouvée ?'**
  String get recordStep2Title;

  /// No description provided for @recordStep2Subtitle.
  ///
  /// In fr, this message translates to:
  /// **'Sélectionnez une espèce du catalogue.'**
  String get recordStep2Subtitle;

  /// No description provided for @recordSelectSpecies.
  ///
  /// In fr, this message translates to:
  /// **'Choisir une espèce'**
  String get recordSelectSpecies;

  /// No description provided for @recordNotSure.
  ///
  /// In fr, this message translates to:
  /// **'Identification à vérifier'**
  String get recordNotSure;

  /// No description provided for @recordNotSureHelp.
  ///
  /// In fr, this message translates to:
  /// **'Le champignon sera marqué « à vérifier » dans votre journal.'**
  String get recordNotSureHelp;

  /// No description provided for @recordQuantity.
  ///
  /// In fr, this message translates to:
  /// **'Combien de champignons ?'**
  String get recordQuantity;

  /// No description provided for @recordStep3Title.
  ///
  /// In fr, this message translates to:
  /// **'Où l\'avez-vous trouvée ?'**
  String get recordStep3Title;

  /// No description provided for @recordStep3PinSubtitle.
  ///
  /// In fr, this message translates to:
  /// **'Optionnelle — le pin est pré-rempli : lieu de la photo, ou votre position actuelle. Déplacez-le pour ajuster, ou passez cette étape pour enregistrer sans lieu.'**
  String get recordStep3PinSubtitle;

  /// No description provided for @recordStep3CircleSubtitle.
  ///
  /// In fr, this message translates to:
  /// **'Un cercle autour du point, de la taille que vous voulez — glissez la poignée pour ajuster le rayon.'**
  String get recordStep3CircleSubtitle;

  /// No description provided for @recordStep3PolygonSubtitle.
  ///
  /// In fr, this message translates to:
  /// **'Placez des points sur la carte — ils sont reliés automatiquement pour délimiter la zone.'**
  String get recordStep3PolygonSubtitle;

  /// No description provided for @recordPhotoPinSubtitle.
  ///
  /// In fr, this message translates to:
  /// **'Les positions des photos sont affichées. Touchez un point pour le retirer, ou la carte pour en ajouter un.'**
  String get recordPhotoPinSubtitle;

  /// No description provided for @recordPhotoCircleSubtitle.
  ///
  /// In fr, this message translates to:
  /// **'Le plus petit cercle contenant toutes les positions des photos est calculé automatiquement.'**
  String get recordPhotoCircleSubtitle;

  /// No description provided for @recordPhotoPolygonSubtitle.
  ///
  /// In fr, this message translates to:
  /// **'Les positions des photos sont reliées par leur enveloppe convexe ; les points intérieurs sont ignorés.'**
  String get recordPhotoPolygonSubtitle;

  /// No description provided for @recordPhotoPointCount.
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =1 {1 point utilisé} other {{count} points utilisés}}'**
  String recordPhotoPointCount(int count);

  /// No description provided for @recordPhotoPolygonHint.
  ///
  /// In fr, this message translates to:
  /// **'Il faut au moins 3 points non alignés pour former une zone.'**
  String get recordPhotoPolygonHint;

  /// No description provided for @semanticsRemoveLocationPoint.
  ///
  /// In fr, this message translates to:
  /// **'Retirer ce point du lieu'**
  String get semanticsRemoveLocationPoint;

  /// No description provided for @locationModePin.
  ///
  /// In fr, this message translates to:
  /// **'Repère'**
  String get locationModePin;

  /// No description provided for @locationModeCircle.
  ///
  /// In fr, this message translates to:
  /// **'Cercle'**
  String get locationModeCircle;

  /// No description provided for @locationModePolygon.
  ///
  /// In fr, this message translates to:
  /// **'Zone'**
  String get locationModePolygon;

  /// No description provided for @recordSkipLocation.
  ///
  /// In fr, this message translates to:
  /// **'Passer cette étape'**
  String get recordSkipLocation;

  /// No description provided for @recordNoLocationNote.
  ///
  /// In fr, this message translates to:
  /// **'Sans lieu, le champignon sera enregistré dans votre journal, mais n’apparaîtra pas sur la carte.'**
  String get recordNoLocationNote;

  /// No description provided for @recordSave.
  ///
  /// In fr, this message translates to:
  /// **'Enregistrer le champignon'**
  String get recordSave;

  /// No description provided for @recordSaveError.
  ///
  /// In fr, this message translates to:
  /// **'Impossible d\'enregistrer le champignon. Réessayez.'**
  String get recordSaveError;

  /// No description provided for @recordNoLocationYet.
  ///
  /// In fr, this message translates to:
  /// **'Pas encore de lieu'**
  String get recordNoLocationYet;

  /// No description provided for @recordLocationUnavailable.
  ///
  /// In fr, this message translates to:
  /// **'Position indisponible — touchez la carte pour placer le pin.'**
  String get recordLocationUnavailable;

  /// No description provided for @recordPolygonHint.
  ///
  /// In fr, this message translates to:
  /// **'Touchez la carte pour ajouter des points'**
  String get recordPolygonHint;

  /// No description provided for @recordCoordinates.
  ///
  /// In fr, this message translates to:
  /// **'{lat}° {latRef} · {lng}° {lngRef}'**
  String recordCoordinates(
    Object lat,
    Object latRef,
    Object lng,
    Object lngRef,
  );

  /// No description provided for @compassNorth.
  ///
  /// In fr, this message translates to:
  /// **'N'**
  String get compassNorth;

  /// No description provided for @compassSouth.
  ///
  /// In fr, this message translates to:
  /// **'S'**
  String get compassSouth;

  /// No description provided for @compassEast.
  ///
  /// In fr, this message translates to:
  /// **'E'**
  String get compassEast;

  /// No description provided for @compassWest.
  ///
  /// In fr, this message translates to:
  /// **'O'**
  String get compassWest;

  /// No description provided for @semanticsClearSearch.
  ///
  /// In fr, this message translates to:
  /// **'Effacer la recherche'**
  String get semanticsClearSearch;

  /// No description provided for @semanticsUndoPoint.
  ///
  /// In fr, this message translates to:
  /// **'Retirer le dernier point'**
  String get semanticsUndoPoint;

  /// No description provided for @semanticsQuantityDecrease.
  ///
  /// In fr, this message translates to:
  /// **'Un de moins'**
  String get semanticsQuantityDecrease;

  /// No description provided for @semanticsQuantityIncrease.
  ///
  /// In fr, this message translates to:
  /// **'Un de plus'**
  String get semanticsQuantityIncrease;

  /// No description provided for @mapSearchHint.
  ///
  /// In fr, this message translates to:
  /// **'Rechercher une espèce…'**
  String get mapSearchHint;

  /// No description provided for @mapFilterSpots.
  ///
  /// In fr, this message translates to:
  /// **'Filtrer les spots'**
  String get mapFilterSpots;

  /// No description provided for @mapRemoveFilter.
  ///
  /// In fr, this message translates to:
  /// **'Retirer le filtre'**
  String get mapRemoveFilter;

  /// No description provided for @mapFilterBySpecies.
  ///
  /// In fr, this message translates to:
  /// **'Filtrer par espèce'**
  String get mapFilterBySpecies;

  /// No description provided for @mapFilterByStatus.
  ///
  /// In fr, this message translates to:
  /// **'Filtrer par statut'**
  String get mapFilterByStatus;

  /// No description provided for @mapFilterAll.
  ///
  /// In fr, this message translates to:
  /// **'Toutes'**
  String get mapFilterAll;

  /// No description provided for @actionEdit.
  ///
  /// In fr, this message translates to:
  /// **'Modifier'**
  String get actionEdit;

  /// No description provided for @harvestEditTitle.
  ///
  /// In fr, this message translates to:
  /// **'Modifier la récolte'**
  String get harvestEditTitle;

  /// No description provided for @actionSave.
  ///
  /// In fr, this message translates to:
  /// **'Enregistrer'**
  String get actionSave;

  /// No description provided for @harvestDelete.
  ///
  /// In fr, this message translates to:
  /// **'Supprimer la récolte'**
  String get harvestDelete;

  /// No description provided for @harvestDeleteConfirm.
  ///
  /// In fr, this message translates to:
  /// **'Supprimer cette récolte ? Cette action est définitive.'**
  String get harvestDeleteConfirm;

  /// No description provided for @harvestQuantity.
  ///
  /// In fr, this message translates to:
  /// **'Quantité'**
  String get harvestQuantity;

  /// No description provided for @harvestSpeciesLabel.
  ///
  /// In fr, this message translates to:
  /// **'Espèce'**
  String get harvestSpeciesLabel;

  /// No description provided for @harvestUncertainLabel.
  ///
  /// In fr, this message translates to:
  /// **'Identification à vérifier'**
  String get harvestUncertainLabel;

  /// No description provided for @harvestNoLocation.
  ///
  /// In fr, this message translates to:
  /// **'Aucune localisation'**
  String get harvestNoLocation;

  /// No description provided for @harvestAddPhoto.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter une photo'**
  String get harvestAddPhoto;

  /// Quantity shown in the harvest edit sheet
  ///
  /// In fr, this message translates to:
  /// **'×{quantity}'**
  String harvestQuantityValue(int quantity);

  /// Visible tile attribution required by the OpenStreetMap Foundation tile usage policy
  ///
  /// In fr, this message translates to:
  /// **'© Contributeurs OpenStreetMap'**
  String get mapAttribution;

  /// Shown on the species page when the species has no harvest
  ///
  /// In fr, this message translates to:
  /// **'Pas encore de récolte de cette espèce.'**
  String get speciesNoHarvests;

  /// Spot page
  ///
  /// In fr, this message translates to:
  /// **'Spot'**
  String get spotPageTitle;

  /// Map and spot list label: spot name followed by its species
  ///
  /// In fr, this message translates to:
  /// **'{spot} ({species})'**
  String spotLabelWithSpecies(String spot, String species);

  /// Spot page
  ///
  /// In fr, this message translates to:
  /// **'Récoltes'**
  String get spotHarvests;

  /// Spot page
  ///
  /// In fr, this message translates to:
  /// **'Spots proches'**
  String get spotNearby;

  /// Spot page
  ///
  /// In fr, this message translates to:
  /// **'Nom du spot'**
  String get spotRenameLabel;

  /// Spot page
  ///
  /// In fr, this message translates to:
  /// **'Modifier le spot'**
  String get spotEditTitle;

  /// Spot page
  ///
  /// In fr, this message translates to:
  /// **'Supprimer le spot'**
  String get spotDelete;

  /// Spot page
  ///
  /// In fr, this message translates to:
  /// **'Voulez-vous vraiment supprimer ce spot ? Ses récoltes conserveront leur position et resteront dans le journal.'**
  String get spotDeleteConfirm;

  /// Title of the spot shape editor
  ///
  /// In fr, this message translates to:
  /// **'Zone du spot'**
  String get spotShapeLabel;

  /// Spot shape editor
  ///
  /// In fr, this message translates to:
  /// **'Choisissez la forme du spot — repère, cercle ou zone — puis ajustez-la sur la carte. Elle remplace la forme actuelle.'**
  String get spotShapeSubtitle;

  /// Titre de la confirmation avant de redessiner un spot composé de plusieurs parties.
  ///
  /// In fr, this message translates to:
  /// **'Remplacer la forme ?'**
  String get spotShapeReplaceTitle;

  /// Corps de la confirmation avant de redessiner un spot composé de plusieurs parties.
  ///
  /// In fr, this message translates to:
  /// **'Ce spot regroupe plusieurs parties. La nouvelle forme remplacera l’ensemble.'**
  String get spotShapeReplaceConfirm;

  /// Action de confirmation du remplacement de la forme d’un spot multi-parties.
  ///
  /// In fr, this message translates to:
  /// **'Remplacer'**
  String get spotShapeReplaceAction;

  /// Spot shape editor, when saving fails
  ///
  /// In fr, this message translates to:
  /// **'Impossible d\'enregistrer le spot. Réessayez.'**
  String get spotShapeSaveError;

  /// Label of the date & time picker row (record flow step 2 and harvest edit sheet)
  ///
  /// In fr, this message translates to:
  /// **'Date et heure'**
  String get harvestDateLabel;

  /// Location editor in edit mode
  ///
  /// In fr, this message translates to:
  /// **'Retirer le lieu'**
  String get editRemoveLocation;

  /// Location editor in edit mode
  ///
  /// In fr, this message translates to:
  /// **'Retirer la position de cette récolte ? Elle restera dans le journal.'**
  String get editRemoveLocationConfirm;

  /// Shown while drawing a point zone with fewer than 3 points
  ///
  /// In fr, this message translates to:
  /// **'{count, plural, =1{Encore 1 point pour fermer la zone} other{Encore {count} points pour fermer la zone}}'**
  String recordPolygonNeedsMore(num count);

  /// Record flow navigation and feedback
  ///
  /// In fr, this message translates to:
  /// **'Retour'**
  String get actionBack;

  /// Record flow navigation and feedback
  ///
  /// In fr, this message translates to:
  /// **'Abandonner cet enregistrement ?'**
  String get recordDiscardTitle;

  /// Record flow navigation and feedback
  ///
  /// In fr, this message translates to:
  /// **'Les photos, l’espèce et le lieu saisis jusqu\'ici seront perdus.'**
  String get recordDiscardConfirm;

  /// Record flow navigation and feedback
  ///
  /// In fr, this message translates to:
  /// **'Abandonner'**
  String get recordDiscardAction;

  /// Record flow navigation and feedback
  ///
  /// In fr, this message translates to:
  /// **'Récolte enregistrée'**
  String get recordSaved;

  /// No description provided for @editLocationSubtitle.
  ///
  /// In fr, this message translates to:
  /// **'Placez le repère là où vous avez trouvé ce champignon. La zone du spot se modifie depuis la page du spot.'**
  String get editLocationSubtitle;

  /// Location editor
  ///
  /// In fr, this message translates to:
  /// **'Rayon : {meters} m'**
  String locationRadius(int meters);

  /// Shown when recenter has no position
  ///
  /// In fr, this message translates to:
  /// **'Votre position n\'est pas encore disponible. Vérifiez que la localisation est activée pour Shrooom.'**
  String get mapLocationUnavailable;

  /// Shown when picking or taking a photo fails
  ///
  /// In fr, this message translates to:
  /// **'La photo n’a pas pu être utilisée. Vérifiez que Shrooom peut accéder à l’appareil photo et à la photothèque.'**
  String get photoPickError;

  /// Map species search
  ///
  /// In fr, this message translates to:
  /// **'Aucune espèce correspondante'**
  String get mapSearchNoResult;

  /// Journal empty state
  ///
  /// In fr, this message translates to:
  /// **'Pas encore de récolte. Enregistrez votre première trouvaille depuis l’accueil !'**
  String get journalEmpty;

  /// No description provided for @catalogueLoading.
  ///
  /// In fr, this message translates to:
  /// **'Chargement du catalogue…'**
  String get catalogueLoading;

  /// No description provided for @catalogueSearchHint.
  ///
  /// In fr, this message translates to:
  /// **'Rechercher un nom…'**
  String get catalogueSearchHint;

  /// No description provided for @catalogueFilterAll.
  ///
  /// In fr, this message translates to:
  /// **'Toutes'**
  String get catalogueFilterAll;

  /// No description provided for @catalogueFilterInSeason.
  ///
  /// In fr, this message translates to:
  /// **'De saison'**
  String get catalogueFilterInSeason;

  /// No description provided for @catalogueFilterFavorites.
  ///
  /// In fr, this message translates to:
  /// **'Favoris'**
  String get catalogueFilterFavorites;

  /// No description provided for @catalogueAddFavorite.
  ///
  /// In fr, this message translates to:
  /// **'Ajouter {species} aux favoris'**
  String catalogueAddFavorite(String species);

  /// Info button in the species picker: opens the sheet without selecting the species
  ///
  /// In fr, this message translates to:
  /// **'Voir la fiche de {species}'**
  String catalogueViewSheet(String species);

  /// No description provided for @catalogueRemoveFavorite.
  ///
  /// In fr, this message translates to:
  /// **'Retirer {species} des favoris'**
  String catalogueRemoveFavorite(String species);

  /// No description provided for @catalogueFavoriteSaveError.
  ///
  /// In fr, this message translates to:
  /// **'Impossible de modifier les favoris. Réessayez.'**
  String get catalogueFavoriteSaveError;

  /// No description provided for @catalogueFavoritesEmpty.
  ///
  /// In fr, this message translates to:
  /// **'Aucun favori pour le moment. Touchez l’étoile d’une espèce pour l’ajouter.'**
  String get catalogueFavoritesEmpty;

  /// No description provided for @catalogueEmpty.
  ///
  /// In fr, this message translates to:
  /// **'Aucune espèce ne correspond à la recherche.'**
  String get catalogueEmpty;

  /// No description provided for @catalogueLoadError.
  ///
  /// In fr, this message translates to:
  /// **'Le catalogue n’a pas pu être chargé.'**
  String get catalogueLoadError;

  /// No description provided for @catalogueRetry.
  ///
  /// In fr, this message translates to:
  /// **'Réessayer'**
  String get catalogueRetry;

  /// No description provided for @edibilityEdible.
  ///
  /// In fr, this message translates to:
  /// **'Comestible'**
  String get edibilityEdible;

  /// No description provided for @edibilityPoisonous.
  ///
  /// In fr, this message translates to:
  /// **'Toxique'**
  String get edibilityPoisonous;

  /// No description provided for @edibilityDeadly.
  ///
  /// In fr, this message translates to:
  /// **'Mortel'**
  String get edibilityDeadly;

  /// No description provided for @edibilityDisputed.
  ///
  /// In fr, this message translates to:
  /// **'Discuté'**
  String get edibilityDisputed;

  /// No description provided for @edibilityUnknown.
  ///
  /// In fr, this message translates to:
  /// **'Non renseigné'**
  String get edibilityUnknown;

  /// No description provided for @edibilityDisputedExplain.
  ///
  /// In fr, this message translates to:
  /// **'Les sources ne s’accordent pas sur la comestibilité. Ne vous fiez pas à cette fiche pour décider de la consommer.'**
  String get edibilityDisputedExplain;

  /// No description provided for @edibilityDeadlyConflictExplain.
  ///
  /// In fr, this message translates to:
  /// **'Les sources divergent, mais le risque mortel est signalé. Ne pas consommer.'**
  String get edibilityDeadlyConflictExplain;

  /// No description provided for @edibilityToxicConflictExplain.
  ///
  /// In fr, this message translates to:
  /// **'Les sources divergent, mais une toxicité est signalée. Ne pas consommer.'**
  String get edibilityToxicConflictExplain;

  /// No description provided for @edibilityUnknownExplain.
  ///
  /// In fr, this message translates to:
  /// **'Les sources ne permettent pas de confirmer la comestibilité. Ne vous fiez pas à cette fiche pour décider de la consommer.'**
  String get edibilityUnknownExplain;

  /// No description provided for @edibilityFlagChoice.
  ///
  /// In fr, this message translates to:
  /// **'Comestible recherché selon les sources'**
  String get edibilityFlagChoice;

  /// No description provided for @edibilityFlagRequiresCooking.
  ///
  /// In fr, this message translates to:
  /// **'Consommation crue déconseillée par les sources'**
  String get edibilityFlagRequiresCooking;

  /// No description provided for @edibilityFlagCaution.
  ///
  /// In fr, this message translates to:
  /// **'Précautions signalées par les sources'**
  String get edibilityFlagCaution;

  /// No description provided for @edibilityFlagAllergenic.
  ///
  /// In fr, this message translates to:
  /// **'Peut provoquer des allergies'**
  String get edibilityFlagAllergenic;

  /// No description provided for @sheetSeason.
  ///
  /// In fr, this message translates to:
  /// **'Saison'**
  String get sheetSeason;

  /// No description provided for @sheetSeasonUnknown.
  ///
  /// In fr, this message translates to:
  /// **'Saison non renseignée'**
  String get sheetSeasonUnknown;

  /// No description provided for @sheetSeasonRange.
  ///
  /// In fr, this message translates to:
  /// **'{from} à {to}'**
  String sheetSeasonRange(String from, String to);

  /// No description provided for @sheetSeasonSource.
  ///
  /// In fr, this message translates to:
  /// **'D’après {count} observations ({region})'**
  String sheetSeasonSource(String count, String region);

  /// No description provided for @sheetSeasonRegionEurope.
  ///
  /// In fr, this message translates to:
  /// **'Europe'**
  String get sheetSeasonRegionEurope;

  /// No description provided for @sheetSeasonRegionWorld.
  ///
  /// In fr, this message translates to:
  /// **'monde entier'**
  String get sheetSeasonRegionWorld;

  /// No description provided for @sheetEcology.
  ///
  /// In fr, this message translates to:
  /// **'Écologie'**
  String get sheetEcology;

  /// No description provided for @sheetEcologyMycorrhizal.
  ///
  /// In fr, this message translates to:
  /// **'Mycorhizien'**
  String get sheetEcologyMycorrhizal;

  /// No description provided for @sheetEcologySaprotrophic.
  ///
  /// In fr, this message translates to:
  /// **'Saprotrophe'**
  String get sheetEcologySaprotrophic;

  /// No description provided for @sheetEcologyParasitic.
  ///
  /// In fr, this message translates to:
  /// **'Parasite'**
  String get sheetEcologyParasitic;

  /// No description provided for @sheetDescription.
  ///
  /// In fr, this message translates to:
  /// **'Description'**
  String get sheetDescription;

  /// No description provided for @sheetHabitat.
  ///
  /// In fr, this message translates to:
  /// **'Habitat et répartition'**
  String get sheetHabitat;

  /// No description provided for @sheetEdibility.
  ///
  /// In fr, this message translates to:
  /// **'Comestibilité et toxicité'**
  String get sheetEdibility;

  /// No description provided for @sheetLookalikes.
  ///
  /// In fr, this message translates to:
  /// **'Espèces de confusion'**
  String get sheetLookalikes;

  /// No description provided for @sheetReferences.
  ///
  /// In fr, this message translates to:
  /// **'Références'**
  String get sheetReferences;

  /// No description provided for @sheetMyHarvests.
  ///
  /// In fr, this message translates to:
  /// **'Mes récoltes de cette espèce'**
  String get sheetMyHarvests;

  /// No description provided for @sheetSafetyWarning.
  ///
  /// In fr, this message translates to:
  /// **'Ne décidez pas de consommer un champignon à partir de cette fiche ou de ses photos. En cas de doute, faites contrôler votre récolte par un spécialiste.'**
  String get sheetSafetyWarning;

  /// No description provided for @sheetSources.
  ///
  /// In fr, this message translates to:
  /// **'Sources et crédits'**
  String get sheetSources;

  /// No description provided for @sheetSourceTexts.
  ///
  /// In fr, this message translates to:
  /// **'Textes adaptés de Wikipédia en français (CC BY-SA 4.0)'**
  String get sheetSourceTexts;

  /// No description provided for @sheetEdibilitySourceMnhn.
  ///
  /// In fr, this message translates to:
  /// **'Risque d’intoxication : Muséum national d’Histoire naturelle'**
  String get sheetEdibilitySourceMnhn;

  /// No description provided for @sheetEdibilitySourceArs.
  ///
  /// In fr, this message translates to:
  /// **'Risque d’intoxication : ARS Normandie'**
  String get sheetEdibilitySourceArs;

  /// No description provided for @sheetEdibilitySourceWikidata.
  ///
  /// In fr, this message translates to:
  /// **'Comestibilité : références Wikidata'**
  String get sheetEdibilitySourceWikidata;

  /// No description provided for @sheetSourceNames.
  ///
  /// In fr, this message translates to:
  /// **'Noms : TAXREF (MNHN, CC BY 4.0), Wikidata (CC0) et Wikipédia. Observations : GBIF.'**
  String get sheetSourceNames;

  /// No description provided for @sheetPhotoCount.
  ///
  /// In fr, this message translates to:
  /// **'Photo {current} sur {total}'**
  String sheetPhotoCount(int current, int total);

  /// No description provided for @sheetPhotoPrevious.
  ///
  /// In fr, this message translates to:
  /// **'Photo précédente'**
  String get sheetPhotoPrevious;

  /// No description provided for @sheetPhotoNext.
  ///
  /// In fr, this message translates to:
  /// **'Photo suivante'**
  String get sheetPhotoNext;

  /// No description provided for @sheetPhotoMissing.
  ///
  /// In fr, this message translates to:
  /// **'Aucune photo disponible'**
  String get sheetPhotoMissing;

  /// No description provided for @sheetPhotoCredit.
  ///
  /// In fr, this message translates to:
  /// **'Photo : {author} · {license} · Wikimedia Commons{modified, select, yes{ (redimensionnée)} other{}}'**
  String sheetPhotoCredit(String author, String license, String modified);

  /// No description provided for @sheetSourceEntry.
  ///
  /// In fr, this message translates to:
  /// **'{source} — « {title} »'**
  String sheetSourceEntry(String source, String title);

  /// No description provided for @sheetSeasonSummary.
  ///
  /// In fr, this message translates to:
  /// **'{months} · {source}'**
  String sheetSeasonSummary(String months, String source);

  /// No description provided for @sheetListSeparator.
  ///
  /// In fr, this message translates to:
  /// **' · '**
  String get sheetListSeparator;

  /// No description provided for @sheetSeasonRangeSeparator.
  ///
  /// In fr, this message translates to:
  /// **', '**
  String get sheetSeasonRangeSeparator;

  /// Map: shown when active filters hide every spot and harvest
  ///
  /// In fr, this message translates to:
  /// **'Aucun spot ne correspond aux filtres.'**
  String get mapNoMatch;

  /// Map: title of the sheet listing spots and harvests too close to be told apart
  ///
  /// In fr, this message translates to:
  /// **'À cet endroit'**
  String get mapGroupTitle;

  /// Map: accessibility label of the badge grouping nearby spots and harvests
  ///
  /// In fr, this message translates to:
  /// **'Groupe de {count} repères'**
  String semanticsMapGroup(int count);

  /// No description provided for @sheetLinkError.
  ///
  /// In fr, this message translates to:
  /// **'Impossible d’ouvrir le lien.'**
  String get sheetLinkError;

  /// No description provided for @sheetLoadError.
  ///
  /// In fr, this message translates to:
  /// **'Cette fiche n’a pas pu être chargée.'**
  String get sheetLoadError;

  /// No description provided for @dataTitle.
  ///
  /// In fr, this message translates to:
  /// **'Données'**
  String get dataTitle;

  /// No description provided for @semanticsOpenData.
  ///
  /// In fr, this message translates to:
  /// **'Ouvrir les données et les sauvegardes'**
  String get semanticsOpenData;

  /// No description provided for @backupExportTitle.
  ///
  /// In fr, this message translates to:
  /// **'Sauvegarder'**
  String get backupExportTitle;

  /// No description provided for @backupExportDescription.
  ///
  /// In fr, this message translates to:
  /// **'Crée un fichier avec vos récoltes, vos spots, vos favoris et vos photos. Vous pourrez l’importer sur un autre appareil.'**
  String get backupExportDescription;

  /// No description provided for @backupExportAction.
  ///
  /// In fr, this message translates to:
  /// **'Exporter une sauvegarde'**
  String get backupExportAction;

  /// No description provided for @backupPickerExportTitle.
  ///
  /// In fr, this message translates to:
  /// **'Enregistrer la sauvegarde'**
  String get backupPickerExportTitle;

  /// No description provided for @backupExportSuccess.
  ///
  /// In fr, this message translates to:
  /// **'Sauvegarde enregistrée.'**
  String get backupExportSuccess;

  /// No description provided for @backupExportError.
  ///
  /// In fr, this message translates to:
  /// **'La sauvegarde a échoué. Réessayez.'**
  String get backupExportError;

  /// No description provided for @backupImportTitle.
  ///
  /// In fr, this message translates to:
  /// **'Restaurer'**
  String get backupImportTitle;

  /// No description provided for @backupImportDescription.
  ///
  /// In fr, this message translates to:
  /// **'Ajoute le contenu d’une sauvegarde aux données de cet appareil. Les éléments identiques sont ignorés et vos données existantes ne sont pas écrasées.'**
  String get backupImportDescription;

  /// No description provided for @backupImportAction.
  ///
  /// In fr, this message translates to:
  /// **'Importer une sauvegarde'**
  String get backupImportAction;

  /// No description provided for @backupPickerImportTitle.
  ///
  /// In fr, this message translates to:
  /// **'Choisir une sauvegarde'**
  String get backupPickerImportTitle;

  /// No description provided for @backupImportConfirmTitle.
  ///
  /// In fr, this message translates to:
  /// **'Importer cette sauvegarde ?'**
  String get backupImportConfirmTitle;

  /// No description provided for @backupImportConfirmMessage.
  ///
  /// In fr, this message translates to:
  /// **'Les nouvelles données seront ajoutées à celles de cet appareil. Les données existantes seront conservées.'**
  String get backupImportConfirmMessage;

  /// No description provided for @backupImportConfirmAction.
  ///
  /// In fr, this message translates to:
  /// **'Importer'**
  String get backupImportConfirmAction;

  /// No description provided for @backupImportSuccess.
  ///
  /// In fr, this message translates to:
  /// **'Import terminé.'**
  String get backupImportSuccess;

  /// No description provided for @backupImportInvalid.
  ///
  /// In fr, this message translates to:
  /// **'Ce fichier n’est pas une sauvegarde Shrooom valide.'**
  String get backupImportInvalid;

  /// No description provided for @backupImportError.
  ///
  /// In fr, this message translates to:
  /// **'L’import a échoué. Réessayez.'**
  String get backupImportError;

  /// Detail page kind shown in the top bar of the catalogue reference sheet
  ///
  /// In fr, this message translates to:
  /// **'Fiche espèce'**
  String get pageSpeciesSheet;

  /// Detail page kind shown in the top bar of the personal harvests of one species
  ///
  /// In fr, this message translates to:
  /// **'Mes récoltes'**
  String get pageSpeciesHarvests;

  /// Detail page kind shown in the top bar of one harvest
  ///
  /// In fr, this message translates to:
  /// **'Récolte'**
  String get pageHarvest;

  /// Link card to the catalogue reference sheet
  ///
  /// In fr, this message translates to:
  /// **'Fiche de l’espèce'**
  String get linkSpeciesSheet;

  /// Link card to the spot holding a harvest
  ///
  /// In fr, this message translates to:
  /// **'Spot'**
  String get linkSpot;

  /// Harvest page location row title and pin editor title
  ///
  /// In fr, this message translates to:
  /// **'Position de la récolte'**
  String get harvestPosition;

  /// Spot page action opening the shape editor
  ///
  /// In fr, this message translates to:
  /// **'Modifier la zone'**
  String get spotEditZone;

  /// Spot page action opening the Map tab centered on the spot
  ///
  /// In fr, this message translates to:
  /// **'Voir sur la carte'**
  String get spotSeeOnMap;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['fr'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'fr':
      return AppLocalizationsFr();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
