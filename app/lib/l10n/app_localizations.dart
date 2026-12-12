import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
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
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('fr'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'Shrooom'**
  String get appTitle;

  /// No description provided for @tabHome.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get tabHome;

  /// No description provided for @tabMushrooms.
  ///
  /// In en, this message translates to:
  /// **'Mushrooms'**
  String get tabMushrooms;

  /// No description provided for @tabMap.
  ///
  /// In en, this message translates to:
  /// **'Map'**
  String get tabMap;

  /// No description provided for @mushroomCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1 {1 mushroom} other {{count} mushrooms}}'**
  String mushroomCount(num count);

  /// No description provided for @speciesCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1 {1 species} other {{count} species}}'**
  String speciesCount(num count);

  /// No description provided for @actionCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get actionCancel;

  /// No description provided for @actionContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get actionContinue;

  /// No description provided for @semanticsRecenter.
  ///
  /// In en, this message translates to:
  /// **'Recenter on my position'**
  String get semanticsRecenter;

  /// No description provided for @semanticsAddPhoto.
  ///
  /// In en, this message translates to:
  /// **'Add a photo'**
  String get semanticsAddPhoto;

  /// No description provided for @semanticsRemovePhoto.
  ///
  /// In en, this message translates to:
  /// **'Remove this photo'**
  String get semanticsRemovePhoto;

  /// No description provided for @semanticsAddPhotoToFind.
  ///
  /// In en, this message translates to:
  /// **'Add a photo to this harvest'**
  String get semanticsAddPhotoToFind;

  /// No description provided for @semanticsPlusOne.
  ///
  /// In en, this message translates to:
  /// **'One more mushroom'**
  String get semanticsPlusOne;

  /// No description provided for @semanticsSeeFindOnMap.
  ///
  /// In en, this message translates to:
  /// **'View this harvest on the map'**
  String get semanticsSeeFindOnMap;

  /// No description provided for @homeGreeting.
  ///
  /// In en, this message translates to:
  /// **'Hello'**
  String get homeGreeting;

  /// No description provided for @homeTodaySection.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get homeTodaySection;

  /// No description provided for @homeRecord.
  ///
  /// In en, this message translates to:
  /// **'Record a mushroom'**
  String get homeRecord;

  /// No description provided for @homeEmptyToday.
  ///
  /// In en, this message translates to:
  /// **'No harvest today — go for a walk!'**
  String get homeEmptyToday;

  /// No description provided for @findsTitle.
  ///
  /// In en, this message translates to:
  /// **'My mushrooms'**
  String get findsTitle;

  /// No description provided for @findsBySpecies.
  ///
  /// In en, this message translates to:
  /// **'Species'**
  String get findsBySpecies;

  /// No description provided for @findsByDate.
  ///
  /// In en, this message translates to:
  /// **'Harvest'**
  String get findsByDate;

  /// No description provided for @findsUncertainChip.
  ///
  /// In en, this message translates to:
  /// **'Maybe?'**
  String get findsUncertainChip;

  /// No description provided for @speciesSeeAllFinds.
  ///
  /// In en, this message translates to:
  /// **'See all harvests'**
  String get speciesSeeAllFinds;

  /// No description provided for @recordStepPhoto.
  ///
  /// In en, this message translates to:
  /// **'Photo'**
  String get recordStepPhoto;

  /// No description provided for @recordStepSpecies.
  ///
  /// In en, this message translates to:
  /// **'Species'**
  String get recordStepSpecies;

  /// No description provided for @recordStepLocation.
  ///
  /// In en, this message translates to:
  /// **'Location'**
  String get recordStepLocation;

  /// No description provided for @recordStep1Title.
  ///
  /// In en, this message translates to:
  /// **'Add photos'**
  String get recordStep1Title;

  /// No description provided for @recordStep1Subtitle.
  ///
  /// In en, this message translates to:
  /// **'Optional — take as many as you like: one per mushroom, or several angles.'**
  String get recordStep1Subtitle;

  /// No description provided for @recordTakePhoto.
  ///
  /// In en, this message translates to:
  /// **'Take a photo'**
  String get recordTakePhoto;

  /// No description provided for @recordPickFromGallery.
  ///
  /// In en, this message translates to:
  /// **'Choose from gallery'**
  String get recordPickFromGallery;

  /// No description provided for @recordStep2Title.
  ///
  /// In en, this message translates to:
  /// **'Which species did you find?'**
  String get recordStep2Title;

  /// No description provided for @recordStep2Subtitle.
  ///
  /// In en, this message translates to:
  /// **'Type the name freely — your past entries are suggested.'**
  String get recordStep2Subtitle;

  /// No description provided for @recordSpeciesHint.
  ///
  /// In en, this message translates to:
  /// **'Type a name…'**
  String get recordSpeciesHint;

  /// No description provided for @recordAlreadyRegistered.
  ///
  /// In en, this message translates to:
  /// **'Already registered'**
  String get recordAlreadyRegistered;

  /// No description provided for @recordCreateSpecies.
  ///
  /// In en, this message translates to:
  /// **'Create “{name}”'**
  String recordCreateSpecies(Object name);

  /// No description provided for @recordNotSure.
  ///
  /// In en, this message translates to:
  /// **'I\'m not sure'**
  String get recordNotSure;

  /// No description provided for @recordNotSureHelp.
  ///
  /// In en, this message translates to:
  /// **'The mushroom will be marked “to verify” in your journal.'**
  String get recordNotSureHelp;

  /// No description provided for @recordQuantity.
  ///
  /// In en, this message translates to:
  /// **'How many mushrooms?'**
  String get recordQuantity;

  /// No description provided for @recordStep3Title.
  ///
  /// In en, this message translates to:
  /// **'Where did you find it?'**
  String get recordStep3Title;

  /// No description provided for @recordStep3PinSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Optional — the pin is prefilled: the photo\'s location, or your current position. Drag it to adjust, or skip this step to record without a location.'**
  String get recordStep3PinSubtitle;

  /// No description provided for @recordStep3CircleSubtitle.
  ///
  /// In en, this message translates to:
  /// **'A circle around the point, as big as you want — drag the handle to adjust the radius.'**
  String get recordStep3CircleSubtitle;

  /// No description provided for @recordStep3PolygonSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Place points on the map — they are connected automatically to outline the zone.'**
  String get recordStep3PolygonSubtitle;

  /// No description provided for @locationModePin.
  ///
  /// In en, this message translates to:
  /// **'Pin'**
  String get locationModePin;

  /// No description provided for @locationModeCircle.
  ///
  /// In en, this message translates to:
  /// **'Circle'**
  String get locationModeCircle;

  /// No description provided for @locationModePolygon.
  ///
  /// In en, this message translates to:
  /// **'Area'**
  String get locationModePolygon;

  /// No description provided for @recordSkipLocation.
  ///
  /// In en, this message translates to:
  /// **'Skip this step'**
  String get recordSkipLocation;

  /// No description provided for @recordNoLocationNote.
  ///
  /// In en, this message translates to:
  /// **'Without a location, the mushroom is recorded in your journal but won\'t appear on the map.'**
  String get recordNoLocationNote;

  /// No description provided for @recordSave.
  ///
  /// In en, this message translates to:
  /// **'Save the mushroom'**
  String get recordSave;

  /// No description provided for @recordSaveError.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t save the mushroom. Please try again.'**
  String get recordSaveError;

  /// No description provided for @recordNoLocationYet.
  ///
  /// In en, this message translates to:
  /// **'No location yet'**
  String get recordNoLocationYet;

  /// No description provided for @recordLocationUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Position unavailable — tap the map to place the pin.'**
  String get recordLocationUnavailable;

  /// No description provided for @recordPolygonHint.
  ///
  /// In en, this message translates to:
  /// **'Tap the map to add points'**
  String get recordPolygonHint;

  /// No description provided for @recordCoordinates.
  ///
  /// In en, this message translates to:
  /// **'{lat}° {latRef} · {lng}° {lngRef}'**
  String recordCoordinates(
    Object lat,
    Object latRef,
    Object lng,
    Object lngRef,
  );

  /// No description provided for @compassNorth.
  ///
  /// In en, this message translates to:
  /// **'N'**
  String get compassNorth;

  /// No description provided for @compassSouth.
  ///
  /// In en, this message translates to:
  /// **'S'**
  String get compassSouth;

  /// No description provided for @compassEast.
  ///
  /// In en, this message translates to:
  /// **'E'**
  String get compassEast;

  /// No description provided for @compassWest.
  ///
  /// In en, this message translates to:
  /// **'W'**
  String get compassWest;

  /// No description provided for @semanticsClearSearch.
  ///
  /// In en, this message translates to:
  /// **'Clear the search'**
  String get semanticsClearSearch;

  /// No description provided for @semanticsUndoPoint.
  ///
  /// In en, this message translates to:
  /// **'Remove the last point'**
  String get semanticsUndoPoint;

  /// No description provided for @semanticsQuantityDecrease.
  ///
  /// In en, this message translates to:
  /// **'One less'**
  String get semanticsQuantityDecrease;

  /// No description provided for @semanticsQuantityIncrease.
  ///
  /// In en, this message translates to:
  /// **'One more'**
  String get semanticsQuantityIncrease;

  /// No description provided for @mapSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search a species…'**
  String get mapSearchHint;

  /// No description provided for @mapFilterSpots.
  ///
  /// In en, this message translates to:
  /// **'Filter spots'**
  String get mapFilterSpots;

  /// No description provided for @mapRemoveFilter.
  ///
  /// In en, this message translates to:
  /// **'Remove filter'**
  String get mapRemoveFilter;

  /// No description provided for @mapFilterBySpecies.
  ///
  /// In en, this message translates to:
  /// **'Filter by species'**
  String get mapFilterBySpecies;

  /// No description provided for @mapFilterAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get mapFilterAll;

  /// No description provided for @harvestEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get harvestEdit;

  /// No description provided for @harvestEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit harvest'**
  String get harvestEditTitle;

  /// No description provided for @harvestSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get harvestSave;

  /// No description provided for @harvestDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete harvest'**
  String get harvestDelete;

  /// No description provided for @harvestDeleteConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete this harvest? This cannot be undone.'**
  String get harvestDeleteConfirm;

  /// No description provided for @harvestQuantity.
  ///
  /// In en, this message translates to:
  /// **'Quantity'**
  String get harvestQuantity;

  /// No description provided for @harvestSpeciesLabel.
  ///
  /// In en, this message translates to:
  /// **'Species'**
  String get harvestSpeciesLabel;

  /// No description provided for @harvestUncertainLabel.
  ///
  /// In en, this message translates to:
  /// **'Uncertain identification'**
  String get harvestUncertainLabel;

  /// No description provided for @harvestNoLocation.
  ///
  /// In en, this message translates to:
  /// **'No location'**
  String get harvestNoLocation;

  /// No description provided for @harvestAddPhoto.
  ///
  /// In en, this message translates to:
  /// **'Add a photo'**
  String get harvestAddPhoto;

  /// No description provided for @speciesEditTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit species'**
  String get speciesEditTitle;

  /// No description provided for @semanticsEditHarvest.
  ///
  /// In en, this message translates to:
  /// **'Edit this harvest'**
  String get semanticsEditHarvest;

  /// No description provided for @semanticsEditSpecies.
  ///
  /// In en, this message translates to:
  /// **'Edit this species'**
  String get semanticsEditSpecies;

  /// No description provided for @semanticsOpenHarvest.
  ///
  /// In en, this message translates to:
  /// **'Open this harvest'**
  String get semanticsOpenHarvest;

  /// No description provided for @harvestEditPosition.
  ///
  /// In en, this message translates to:
  /// **'Edit position'**
  String get harvestEditPosition;

  /// Quantity shown in the harvest edit sheet
  ///
  /// In en, this message translates to:
  /// **'×{quantity}'**
  String harvestQuantityValue(int quantity);

  /// Visible tile attribution required by the OpenStreetMap Foundation tile usage policy
  ///
  /// In en, this message translates to:
  /// **'© OpenStreetMap contributors'**
  String get mapAttribution;

  /// Shown on the species page when the species has no harvest
  ///
  /// In en, this message translates to:
  /// **'No harvest of this species yet.'**
  String get speciesNoHarvests;

  /// Spot page
  ///
  /// In en, this message translates to:
  /// **'Spot'**
  String get spotPageTitle;

  /// Spot page
  ///
  /// In en, this message translates to:
  /// **'Harvests'**
  String get spotHarvests;

  /// Spot page
  ///
  /// In en, this message translates to:
  /// **'Nearby spots'**
  String get spotNearby;

  /// Spot page
  ///
  /// In en, this message translates to:
  /// **'Spot name'**
  String get spotRenameLabel;

  /// Spot page
  ///
  /// In en, this message translates to:
  /// **'Edit spot'**
  String get spotEditTitle;

  /// Spot page
  ///
  /// In en, this message translates to:
  /// **'Delete spot'**
  String get spotDelete;

  /// Spot page
  ///
  /// In en, this message translates to:
  /// **'The spot is removed. Its harvests keep their position and stay in the journal.'**
  String get spotDeleteConfirm;

  /// Label of the date & time picker row (record flow step 2 and harvest edit sheet)
  ///
  /// In en, this message translates to:
  /// **'Date & time'**
  String get harvestDateLabel;

  /// Location editor in edit mode
  ///
  /// In en, this message translates to:
  /// **'Remove location'**
  String get editRemoveLocation;

  /// Location editor in edit mode
  ///
  /// In en, this message translates to:
  /// **'Remove this harvest\'s location? The harvest stays in the journal.'**
  String get editRemoveLocationConfirm;

  /// Species rename merge confirmation
  ///
  /// In en, this message translates to:
  /// **'Merge species?'**
  String get speciesMergeConfirmTitle;

  /// Species rename merge confirmation
  ///
  /// In en, this message translates to:
  /// **'\"{name}\" already exists. Renaming merges this species into it — all harvests are moved and this name disappears. This cannot be undone.'**
  String speciesMergeConfirmBody(String name);

  /// Species rename merge confirmation
  ///
  /// In en, this message translates to:
  /// **'Merge'**
  String get speciesMergeConfirmAction;

  /// Shown while drawing a point zone with fewer than 3 points
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{One more point to close the zone} other{{count} more points to close the zone}}'**
  String recordPolygonNeedsMore(num count);

  /// Species page, when the species has no harvest
  ///
  /// In en, this message translates to:
  /// **'Delete species'**
  String get speciesDelete;

  /// Species page, when the species has no harvest
  ///
  /// In en, this message translates to:
  /// **'This species has no harvest. Delete it?'**
  String get speciesDeleteConfirm;

  /// Record flow navigation and feedback
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get actionBack;

  /// Record flow navigation and feedback
  ///
  /// In en, this message translates to:
  /// **'Discard this record?'**
  String get recordDiscardTitle;

  /// Record flow navigation and feedback
  ///
  /// In en, this message translates to:
  /// **'Photos, species and location entered so far will be lost.'**
  String get recordDiscardConfirm;

  /// Record flow navigation and feedback
  ///
  /// In en, this message translates to:
  /// **'Discard'**
  String get recordDiscardAction;

  /// Record flow navigation and feedback
  ///
  /// In en, this message translates to:
  /// **'Harvest recorded'**
  String get recordSaved;

  /// No description provided for @editLocationSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Move the pin or adjust the zone, then save.'**
  String get editLocationSubtitle;

  /// Location editor
  ///
  /// In en, this message translates to:
  /// **'Radius: {meters} m'**
  String locationRadius(int meters);

  /// Shown when recenter has no position
  ///
  /// In en, this message translates to:
  /// **'Your location is not available yet. Check that location is enabled for Shrooom.'**
  String get mapLocationUnavailable;

  /// Shown when picking or taking a photo fails
  ///
  /// In en, this message translates to:
  /// **'The photo could not be used. Check that Shrooom may use the camera and the photo library.'**
  String get photoPickError;

  /// Map species search
  ///
  /// In en, this message translates to:
  /// **'No matching species'**
  String get mapSearchNoResult;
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
      <String>['en', 'fr'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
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
