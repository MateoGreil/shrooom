import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

import 'core/theme/app_theme.dart';
import 'data/photo_store.dart';
import 'data/providers.dart';
import 'app/home_shell.dart';
import 'l10n/app_localizations.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  final documentsDir = await getApplicationDocumentsDirectory();
  await PhotoStore(documentsDir).purgeTemporary();
  runApp(
    ProviderScope(
      overrides: [photoStoreDirProvider.overrideWithValue(documentsDir)],
      child: const ShrooomApp(),
    ),
  );
}

class ShrooomApp extends StatelessWidget {
  const ShrooomApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
      debugShowCheckedModeBanner: false,
      localizationsDelegates: const [
        ...AppLocalizations.localizationsDelegates,
        ...GlobalMaterialLocalizations.delegates,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      theme: AppTheme.light(),
      home: const HomeShell(),
    );
  }
}
