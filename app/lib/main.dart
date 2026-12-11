import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

import 'core/theme/app_theme.dart';
import 'data/providers.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final documentsDir = await getApplicationDocumentsDirectory();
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
      title: 'Shrooom',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      home: const Scaffold(
        body: Center(child: Text('Shrooom')),
      ),
    );
  }
}
