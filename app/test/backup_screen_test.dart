import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shrooom/core/theme/app_theme.dart';
import 'package:shrooom/data/backup/backup_file_picker.dart';
import 'package:shrooom/data/backup/backup_model.dart';
import 'package:shrooom/data/backup/backup_service.dart';
import 'package:shrooom/data/db/database.dart';
import 'package:shrooom/data/photo_store.dart';
import 'package:shrooom/data/providers.dart';
import 'package:shrooom/features/backup/backup_screen.dart';
import 'package:shrooom/l10n/app_localizations.dart';

import 'support/widget_test_support.dart';

class _FakeBackupFilePicker implements BackupFilePicker {
  Uint8List? pickedBytes;
  Uint8List? savedBytes;
  String? savedFileName;
  int pickCount = 0;
  int saveCount = 0;
  Completer<Uint8List>? pickCompleter;

  @override
  Future<Uint8List?> pickBackup({required String dialogTitle}) async {
    pickCount++;
    final completer = pickCompleter;
    if (completer != null) return completer.future;
    return pickedBytes;
  }

  @override
  Future<bool> saveBackup({
    required String fileName,
    required Uint8List bytes,
    required String dialogTitle,
  }) async {
    saveCount++;
    savedFileName = fileName;
    savedBytes = bytes;
    return true;
  }
}

class _FakeBackupService extends BackupService {
  _FakeBackupService(AppDatabase db, Directory directory)
    : super(db, PhotoStore(directory), directory);

  Completer<Uint8List>? exportCompleter;
  var restoreCount = 0;

  @override
  Future<Uint8List> createBackup() {
    final completer = exportCompleter;
    return completer == null ? super.createBackup() : completer.future;
  }

  @override
  Future<BackupImportResult> restoreBackup(Uint8List bytes) {
    restoreCount++;
    return super.restoreBackup(bytes);
  }
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  late AppDatabase db;
  late Directory directory;
  late _FakeBackupFilePicker filePicker;
  late BackupService service;

  setUp(() {
    db = openTestDatabase();
    directory = Directory.systemTemp.createTempSync('shrooom-backup-screen');
    filePicker = _FakeBackupFilePicker();
    service = BackupService(db, PhotoStore(directory), directory);
  });

  tearDown(() async {
    await directory.delete(recursive: true);
  });

  Future<void> pumpScreen(WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          photoStoreDirProvider.overrideWithValue(directory),
          backupServiceProvider.overrideWithValue(service),
          backupFilePickerProvider.overrideWithValue(filePicker),
          photoBootProvider.overrideWithValue(const AsyncData<void>(null)),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          locale: const Locale('fr'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const BackupScreen()),
              ),
              child: const Text('Open backup'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open backup'));
    await tester.pumpAndSettle();
  }

  testWidgets('export and import use the selected backup file', (tester) async {
    await pumpScreen(tester);

    await tester.tap(find.text('Exporter une sauvegarde'));
    await tester.pumpAndSettle();

    expect(filePicker.savedFileName, startsWith('shrooom-backup-'));
    expect(filePicker.savedFileName, endsWith('.zip'));
    expect(filePicker.savedBytes, isNotEmpty);
    expect(find.text('Sauvegarde enregistrée.'), findsOneWidget);

    filePicker.pickedBytes = filePicker.savedBytes;
    await tester.tap(find.text('Importer une sauvegarde'));
    await tester.pumpAndSettle();
    expect(find.text('Importer cette sauvegarde ?'), findsOneWidget);

    await tester.tap(find.text('Importer'));
    await tester.pumpAndSettle();

    expect(filePicker.pickCount, 1);
    expect(find.text('Import terminé.'), findsOneWidget);

    await closeTestApp(tester, db);
  });

  testWidgets('an invalid import shows a useful error', (tester) async {
    filePicker.pickedBytes = Uint8List.fromList([1, 2, 3]);
    await pumpScreen(tester);

    await tester.tap(find.text('Importer une sauvegarde'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Importer'));
    await tester.pumpAndSettle();

    expect(
      find.text('Ce fichier n’est pas une sauvegarde Shrooom valide.'),
      findsOneWidget,
    );

    await closeTestApp(tester, db);
  });

  testWidgets('leaving during export does not open the native save dialog', (
    tester,
  ) async {
    service = _FakeBackupService(db, directory);
    (service as _FakeBackupService).exportCompleter = Completer<Uint8List>();
    await pumpScreen(tester);

    await tester.tap(find.text('Exporter une sauvegarde'));
    await tester.pump();
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    (service as _FakeBackupService).exportCompleter!.complete(
      Uint8List.fromList([1]),
    );
    await tester.pumpAndSettle();

    expect(filePicker.saveCount, 0);

    await closeTestApp(tester, db);
  });

  testWidgets('leaving during file selection does not restore the backup', (
    tester,
  ) async {
    service = _FakeBackupService(db, directory);
    filePicker.pickCompleter = Completer<Uint8List>();
    await pumpScreen(tester);

    await tester.tap(find.text('Importer une sauvegarde'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Importer'));
    await tester.pump();
    await tester.pump();
    expect(filePicker.pickCount, 1);

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    filePicker.pickCompleter!.complete(Uint8List.fromList([1]));
    await tester.pumpAndSettle();

    expect((service as _FakeBackupService).restoreCount, 0);

    await closeTestApp(tester, db);
  });
}
