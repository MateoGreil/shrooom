import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../l10n/app_localizations.dart';

String harvestDay(BuildContext context, DateTime day) {
  final l10n = AppLocalizations.of(context);
  final now = DateTime.now();
  final pattern = day.year == now.year ? 'd MMMM' : 'd MMMM yyyy';
  return DateFormat(pattern, l10n.localeName).format(day);
}

String harvestDateTime(BuildContext context, DateTime moment) {
  final l10n = AppLocalizations.of(context);
  final now = DateTime.now();
  final dayPattern = moment.year == now.year
      ? 'EEEE d MMMM'
      : 'EEEE d MMMM yyyy';
  final day = DateFormat(dayPattern, l10n.localeName).format(moment);
  final time = DateFormat.jm(l10n.localeName).format(moment);
  return '$day · $time';
}

String shortDateTime(BuildContext context, DateTime moment) {
  final l10n = AppLocalizations.of(context);
  final day = DateFormat('EEE d MMMM', l10n.localeName).format(moment);
  final time = DateFormat.jm(l10n.localeName).format(moment);
  return '$day · $time';
}

String formatDistance(BuildContext context, double meters) {
  final l10n = AppLocalizations.of(context);
  if (meters < 1000) {
    return '${NumberFormat.decimalPattern(l10n.localeName).format(meters.round())} m';
  }
  return '${NumberFormat.decimalPattern(l10n.localeName).format(meters / 1000)} km';
}

String formatCoordinates(
  AppLocalizations l10n,
  double latitude,
  double longitude,
) {
  final format = NumberFormat.decimalPatternDigits(
    locale: l10n.localeName,
    decimalDigits: 3,
  );
  return l10n.recordCoordinates(
    format.format(latitude.abs()),
    latitude >= 0 ? l10n.compassNorth : l10n.compassSouth,
    format.format(longitude.abs()),
    longitude >= 0 ? l10n.compassEast : l10n.compassWest,
  );
}
