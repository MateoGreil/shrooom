// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Shrooom';

  @override
  String get tabHome => 'Home';

  @override
  String get tabMushrooms => 'Mushrooms';

  @override
  String get tabMap => 'Map';

  @override
  String mushroomCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count mushrooms',
      one: '1 mushroom',
    );
    return '$_temp0';
  }

  @override
  String speciesCount(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count species',
      one: '1 species',
    );
    return '$_temp0';
  }

  @override
  String get actionCancel => 'Cancel';

  @override
  String get actionContinue => 'Continue';

  @override
  String get semanticsRecenter => 'Recenter on my position';

  @override
  String get semanticsAddPhoto => 'Add a photo';

  @override
  String get semanticsRemovePhoto => 'Remove this photo';

  @override
  String get semanticsAddPhotoToFind => 'Add a photo to this harvest';

  @override
  String get semanticsPlusOne => 'One more mushroom';

  @override
  String get semanticsSeeFindOnMap => 'View this harvest on the map';

  @override
  String get homeGreeting => 'Hello';

  @override
  String get homeTodaySection => 'Today';

  @override
  String get homeRecord => 'Record a mushroom';

  @override
  String get homeEmptyToday => 'No harvest today — go for a walk!';

  @override
  String get findsTitle => 'My mushrooms';

  @override
  String get findsBySpecies => 'Species';

  @override
  String get findsByDate => 'Harvest';

  @override
  String get findsUncertainChip => 'Maybe?';

  @override
  String get speciesSeeAllFinds => 'See all harvests';

  @override
  String get recordStepPhoto => 'Photo';

  @override
  String get recordStepSpecies => 'Species';

  @override
  String get recordStepLocation => 'Location';

  @override
  String get recordStep1Title => 'Add photos';

  @override
  String get recordStep1Subtitle =>
      'Optional — take as many as you like: one per mushroom, or several angles.';

  @override
  String get recordTakePhoto => 'Take a photo';

  @override
  String get recordPickFromGallery => 'Choose from gallery';

  @override
  String get recordStep2Title => 'Which species did you find?';

  @override
  String get recordStep2Subtitle =>
      'Type the name freely — your past entries are suggested.';

  @override
  String get recordSpeciesHint => 'Type a name…';

  @override
  String get recordAlreadyRegistered => 'Already registered';

  @override
  String recordCreateSpecies(Object name) {
    return 'Create “$name”';
  }

  @override
  String get recordNotSure => 'I\'m not sure';

  @override
  String get recordNotSureHelp =>
      'The mushroom will be marked “to verify” in your journal.';

  @override
  String get recordQuantity => 'How many mushrooms?';

  @override
  String get recordStep3Title => 'Where did you find it?';

  @override
  String get recordStep3PinSubtitle =>
      'Optional — the pin is prefilled: the photo\'s location, or your current position. Drag it to adjust, or skip this step to record without a location.';

  @override
  String get recordStep3CircleSubtitle =>
      'A circle around the point, as big as you want — drag the handle to adjust the radius.';

  @override
  String get recordStep3PolygonSubtitle =>
      'Place points on the map — they are connected automatically to outline the zone.';

  @override
  String get locationModePin => 'Pin';

  @override
  String get locationModeCircle => 'Circle';

  @override
  String get locationModePolygon => 'Area';

  @override
  String get recordSkipLocation => 'Skip this step';

  @override
  String get recordNoLocationNote =>
      'Without a location, the mushroom is recorded in your journal but won\'t appear on the map.';

  @override
  String get recordSave => 'Save the mushroom';

  @override
  String get recordSaveError =>
      'Couldn\'t save the mushroom. Please try again.';

  @override
  String get recordNoLocationYet => 'No location yet';

  @override
  String get recordLocationUnavailable =>
      'Position unavailable — tap the map to place the pin.';

  @override
  String get recordPolygonHint => 'Tap the map to add points';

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
  String get compassWest => 'W';

  @override
  String get semanticsClearSearch => 'Clear the search';

  @override
  String get semanticsUndoPoint => 'Remove the last point';

  @override
  String get semanticsQuantityDecrease => 'One less';

  @override
  String get semanticsQuantityIncrease => 'One more';

  @override
  String get mapSearchHint => 'Search a species…';

  @override
  String get mapFilterSpots => 'Filter spots';

  @override
  String get mapRemoveFilter => 'Remove filter';

  @override
  String get mapFilterBySpecies => 'Filter by species';

  @override
  String get mapFilterAll => 'All';

  @override
  String get harvestEdit => 'Edit';

  @override
  String get harvestEditTitle => 'Edit harvest';

  @override
  String get harvestSave => 'Save';

  @override
  String get harvestDelete => 'Delete harvest';

  @override
  String get harvestDeleteConfirm =>
      'Delete this harvest? This cannot be undone.';

  @override
  String get harvestQuantity => 'Quantity';

  @override
  String get harvestSpeciesLabel => 'Species';

  @override
  String get harvestUncertainLabel => 'Uncertain identification';

  @override
  String get harvestNoLocation => 'No location';

  @override
  String get harvestAddPhoto => 'Add a photo';

  @override
  String get speciesEditTitle => 'Edit species';

  @override
  String get semanticsEditHarvest => 'Edit this harvest';

  @override
  String get semanticsEditSpecies => 'Edit this species';

  @override
  String get semanticsOpenHarvest => 'Open this harvest';

  @override
  String get harvestEditPosition => 'Edit position';

  @override
  String harvestQuantityValue(int quantity) {
    return '×$quantity';
  }

  @override
  String get mapAttribution => '© OpenStreetMap contributors';

  @override
  String get speciesNoHarvests => 'No harvest of this species yet.';

  @override
  String get spotPageTitle => 'Spot';

  @override
  String get spotHarvests => 'Harvests';

  @override
  String get spotNearby => 'Nearby spots';

  @override
  String get spotRenameLabel => 'Spot name';

  @override
  String get spotEditTitle => 'Edit spot';

  @override
  String get spotDelete => 'Delete spot';

  @override
  String get spotDeleteConfirm =>
      'The spot is removed. Its harvests keep their position and stay in the journal.';

  @override
  String get harvestDateLabel => 'Date & time';

  @override
  String get editRemoveLocation => 'Remove location';

  @override
  String get editRemoveLocationConfirm =>
      'Remove this harvest\'s location? The harvest stays in the journal.';

  @override
  String get speciesMergeConfirmTitle => 'Merge species?';

  @override
  String speciesMergeConfirmBody(String name) {
    return '\"$name\" already exists. Renaming merges this species into it — all harvests are moved and this name disappears. This cannot be undone.';
  }

  @override
  String get speciesMergeConfirmAction => 'Merge';

  @override
  String recordPolygonNeedsMore(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count more points to close the zone',
      one: 'One more point to close the zone',
    );
    return '$_temp0';
  }

  @override
  String get speciesDelete => 'Delete species';

  @override
  String get speciesDeleteConfirm => 'This species has no harvest. Delete it?';

  @override
  String get actionBack => 'Back';

  @override
  String get recordDiscardTitle => 'Discard this record?';

  @override
  String get recordDiscardConfirm =>
      'Photos, species and location entered so far will be lost.';

  @override
  String get recordDiscardAction => 'Discard';

  @override
  String get recordSaved => 'Harvest recorded';

  @override
  String get editLocationSubtitle =>
      'Move the pin or adjust the zone, then save.';

  @override
  String locationRadius(int meters) {
    return 'Radius: $meters m';
  }

  @override
  String get mapLocationUnavailable =>
      'Your location is not available yet. Check that location is enabled for Shrooom.';

  @override
  String get photoPickError =>
      'The photo could not be used. Check that Shrooom may use the camera and the photo library.';

  @override
  String get mapSearchNoResult => 'No matching species';
}
