import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

import 'app/home_shell.dart';
import 'core/theme/app_theme.dart';
import 'data/catalog/catalog_repository.dart';
import 'data/providers.dart';
import 'l10n/app_localizations.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  final documentsDir = await getApplicationDocumentsDirectory();
  final container = ProviderContainer(
    overrides: [photoStoreDirProvider.overrideWithValue(documentsDir)],
  );
  runApp(
    UncontrolledProviderScope(container: container, child: const ShrooomApp()),
  );
  unawaited(container.read(photoBootProvider.future));
  unawaited(_syncCatalogNames(container));
}

Future<void> _syncCatalogNames(ProviderContainer container) async {
  try {
    await container
        .read(speciesRepositoryProvider)
        .refreshCatalogNames(() => container.read(catalogIndexProvider.future));
  } catch (error) {
    debugPrint('catalog names sync failed: $error');
  }
}

class ShrooomApp extends StatelessWidget {
  const ShrooomApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
      debugShowCheckedModeBanner: false,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      theme: AppTheme.light(),
      home: const HomeShell(),
    );
  }
}
