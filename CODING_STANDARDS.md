# Coding standards — reviewers' checklist

What reviewers expect on diffs in `app/`. Each section is the repo's working pattern — copy it, don't improvise.

## Widget tests — the full ritual

```dart
import 'dart:io';

import 'package:drift/drift.dart' show DatabaseConnection, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/widgets.dart' show SizedBox;
import 'package:flutter_test/flutter_test.dart';

class _NoNetworkHttpOverrides extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) =>
      _NoNetworkHttpClient();
}

class _NoNetworkHttpClient implements HttpClient {
  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnsupportedError('network disabled in widget tests');
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  HttpOverrides.global = _NoNetworkHttpOverrides();

  testWidgets('...', (tester) async {
    final db = AppDatabase.forTesting(
      DatabaseConnection(
        NativeDatabase.memory(),
        closeStreamsSynchronously: true,
      ),
    );
    final tmpDir = Directory.systemTemp.createTempSync('shrooom-photos');
    addTearDown(() => tmpDir.deleteSync(recursive: true));
    await tester.pumpWidget(ProviderScope(
      overrides: [
        databaseProvider.overrideWithValue(db),
        photoStoreDirProvider.overrideWithValue(tmpDir),
      ],
      child: const ShrooomApp(),
    ));
    // ... assertions ...

    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
    await db.close();
  });
}
```

- **Database**: always `AppDatabase.forTesting(DatabaseConnection(NativeDatabase.memory(), closeStreamsSynchronously: true))`.
- **Test main**: set `driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;` once at the top.
- **Map renders**: install the `HttpOverrides` no-network class (flutter_map keeps sockets alive → the test process hangs otherwise).
- **Teardown**: `pumpWidget(const SizedBox())` → `pumpAndSettle()` → `db.close()` at the END of the test body — `tearDown` runs under FakeAsync and drift leaves a pending Timer there.
- **Working example**: `app/test/shell_test.dart`.

## Riverpod 3

- **Providers**: `Notifier` / `NotifierProvider` — `StateProvider` is legacy, don't add it. Pattern example: `tabIndexProvider` in `app/lib/shared/widgets/shroom_tab_bar.dart`.
- **Self-refresh**: inside a controller call `ref.invalidateSelf()` — `ref.invalidate(ownProvider)` throws "a provider cannot depend on itself".

## Drift 2.36

- **Foreign keys**: `text().references(SpotsTable, #id, onDelete: KeyAction.cascade)` — Type + `#symbol`, not a closure.
- **Left joins**: `leftOuterJoin(...)` — there is no `leftJoin` in Drift 2.36.
- **Reactive queries across tables**: `Stream.merge` doesn't exist in pure Dart — drive an `asyncMap` from an `async*` trigger stream; see `SpotRepository.watchAll` in `app/lib/data/repositories/spot_repository.dart`.

## l10n

- **New string**: add the key to BOTH `app_en.arb` (template) and `app_fr.arb`, then run `flutter gen-l10n`.
- **Tests**: the test locale is `en` — assert English strings (`find.text('Home')`, not `'Accueil'`).

## Theme

- **Colors**: `AppColors` tokens only (`app/lib/core/theme/`) — `Colors.green` or raw hex fail review.
- **Fonts**: Fraunces / Nunito Sans come wired through `Theme.of(context).textTheme` — use its text styles; hand-write a `TextStyle` only where the theme has no rung for it.
