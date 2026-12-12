import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:drift/drift.dart' show DatabaseConnection;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:shrooom/core/theme/app_theme.dart';
import 'package:shrooom/data/db/database.dart';
import 'package:shrooom/data/photo_store.dart';
import 'package:shrooom/data/providers.dart';
import 'package:shrooom/data/repositories/find_repository.dart';
import 'package:shrooom/data/repositories/species_repository.dart';
import 'package:shrooom/features/finds/finds_screen.dart';
import 'package:shrooom/features/species/species_screen.dart';
import 'package:shrooom/l10n/app_localizations.dart';

class _LocalizedApp extends StatelessWidget {
  const _LocalizedApp({required this.home});

  final Widget home;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      theme: AppTheme.light(),
      localizationsDelegates: const [
        ...AppLocalizations.localizationsDelegates,
        ...GlobalMaterialLocalizations.delegates,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      home: home,
    );
  }
}

final Uint8List tinyPng = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA60e6kgAAAABJRU5ErkJggg==',
);

AppDatabase newTestDb() => AppDatabase.forTesting(
  DatabaseConnection(NativeDatabase.memory(), closeStreamsSynchronously: true),
);

Future<void> drainAndClose(WidgetTester tester, AppDatabase db) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump();
  await db.close();
}

void main() {
  testWidgets('journal vide : message d\'état au lieu d\'un écran blanc', (
    tester,
  ) async {
    final db = newTestDb();
    final tmpDir = Directory.systemTemp.createTempSync('shrooom-journal-empty');
    addTearDown(() => tmpDir.deleteSync(recursive: true));
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          photoStoreDirProvider.overrideWithValue(tmpDir),
        ],
        child: const _LocalizedApp(home: FindsScreen()),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.text('No harvest yet. Record your first find from the home screen!'),
      findsOneWidget,
    );
    await drainAndClose(tester, db);
  });

  testWidgets('page espèce : le titre suit le renommage sans quitter la page', (
    tester,
  ) async {
    final db = newTestDb();
    final tmpDir = Directory.systemTemp.createTempSync('shrooom-rename');
    addTearDown(() => tmpDir.deleteSync(recursive: true));

    late String cepeId;
    await tester.runAsync(() async {
      final store = PhotoStore(tmpDir);
      final speciesRepo = SpeciesRepository(db);
      final findRepo = FindRepository(db, store, SpeciesRepository(db));
      final cepe = await speciesRepo.getOrCreateByName('Cèpe');
      cepeId = cepe.id;
      await findRepo.save(
        FindDraft(
          speciesId: cepe.id,
          quantity: 1,
          foundAt: DateTime(2026, 10, 14, 9, 30),
        ),
      );
    });

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          photoStoreDirProvider.overrideWithValue(tmpDir),
        ],
        child: _LocalizedApp(
          home: SpeciesScreen(speciesId: cepeId, speciesName: 'Cèpe'),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Cèpe'), findsOneWidget);

    await tester.tap(find.text('Edit'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Cèpe de Bordeaux');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(
      find.text('Cèpe de Bordeaux'),
      findsOneWidget,
      reason: 'le titre de la page reflète le nouveau nom sans la quitter',
    );
    expect(find.text('Cèpe'), findsNothing);

    await drainAndClose(tester, db);
  });

  testWidgets('journal — une espèce sans récolte reste dans la liste', (
    tester,
  ) async {
    final db = newTestDb();
    final tmpDir = Directory.systemTemp.createTempSync('shrooom-journal-empty');
    addTearDown(() => tmpDir.deleteSync(recursive: true));

    await tester.runAsync(() async {
      final store = PhotoStore(tmpDir);
      final speciesRepo = SpeciesRepository(db);
      final findRepo = FindRepository(db, store, SpeciesRepository(db));
      final cepe = await speciesRepo.getOrCreateByName('Cèpe');
      await speciesRepo.getOrCreateByName('Chanterelle');
      await findRepo.save(
        FindDraft(
          speciesId: cepe.id,
          quantity: 2,
          foundAt: DateTime(2026, 10, 14, 9, 30),
        ),
      );
    });

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          photoStoreDirProvider.overrideWithValue(tmpDir),
        ],
        child: const _LocalizedApp(home: FindsScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Cèpe'), findsOneWidget);
    expect(
      find.text('Chanterelle'),
      findsOneWidget,
      reason: 'l\'espèce sans récolte reste visible',
    );
    expect(
      find.text('2 species'),
      findsOneWidget,
      reason: 'l\'en-tête compte toutes les espèces',
    );

    await drainAndClose(tester, db);
  });

  testWidgets('journal — par espèces agrège une ligne par espèce, '
      'par date sectionne et montre la pastille incertaine', (tester) async {
    final db = newTestDb();
    final tmpDir = Directory.systemTemp.createTempSync('shrooom-journal');
    addTearDown(() => tmpDir.deleteSync(recursive: true));

    await tester.runAsync(() async {
      final store = PhotoStore(tmpDir);
      final speciesRepo = SpeciesRepository(db);
      final findRepo = FindRepository(db, store, SpeciesRepository(db));

      final cepe = await speciesRepo.getOrCreateByName('Cèpe de Bordeaux');
      final girolle = await speciesRepo.getOrCreateByName('Girolle');

      final photo = await store.saveTemporary(tinyPng, fileExtension: 'png');
      final photoName = photo.uri.pathSegments.last;

      await findRepo.save(
        FindDraft(
          speciesId: cepe.id,
          quantity: 2,
          foundAt: DateTime(2026, 10, 14, 9, 30),
          photos: [DraftPhoto(fileName: photoName)],
        ),
      );
      await findRepo.save(
        FindDraft(
          speciesId: girolle.id,
          quantity: 2,
          uncertain: true,
          foundAt: DateTime(2026, 10, 12, 10, 0),
        ),
      );
      await findRepo.save(
        FindDraft(
          speciesId: cepe.id,
          quantity: 1,
          foundAt: DateTime(2026, 10, 5, 8, 0),
        ),
      );
    });

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          photoStoreDirProvider.overrideWithValue(tmpDir),
        ],
        child: const _LocalizedApp(home: FindsScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('My mushrooms'), findsOneWidget);
    expect(find.text('2 species'), findsOneWidget);
    expect(find.text('Cèpe de Bordeaux'), findsOneWidget);
    expect(find.text('Girolle'), findsOneWidget);
    expect(
      find.text('×3'),
      findsOneWidget,
      reason: 'les 2 trouvailles de cèpes totalisent 3 champignons',
    );

    await tester.tap(find.text('Harvest'));
    await tester.pumpAndSettle();

    expect(find.text('14 October'), findsOneWidget);
    expect(find.text('12 October'), findsOneWidget);
    expect(find.text('5 October'), findsOneWidget);
    expect(find.text('2 mushrooms'), findsNWidgets(2));
    expect(find.text('1 mushroom'), findsOneWidget);
    expect(
      find.textContaining(RegExp('maybe?', caseSensitive: false)),
      findsOneWidget,
      reason: 'la trouvaille girolle incertaine porte la pastille',
    );

    await drainAndClose(tester, db);
  });
}
