# 🍄 Shrooom

[![CI](https://git.greil.fr/mat/shrooom/actions/workflows/ci.yml/badge.svg?branch=main)](https://git.greil.fr/mat/shrooom/actions?workflow=ci)

A mushroom-foraging companion app: record your finds, map your spots, keep your photos — and eventually learn to recognize species.

Built with Flutter, **fully offline** in its first milestone: all data (finds, spots, photos) lives on the device. A progressive path to online is planned (local backup export → auto-sync via Nextcloud → cloud backend). See [`ROADMAP.md`](ROADMAP.md) *(in French — the living product document)*.

## Milestone 1 — Find logging & spots

- **Record a find** in three steps: photo (optional) → species name (free text with autocomplete from your own entries; unknown names are created on the fly) → location (pin prefilled from the photo's EXIF GPS or the current location, draggable)
- **Spots are geometric shapes**: a point, a circle, or a polygon area — and a spot can hold several parts (e.g. circle + area)
- **Automatic merging**: saving a shape that overlaps an existing spot merges into it (as an extra part); overlapping several spots merges them together; otherwise a new spot is created. After every save, parts fully covered by another part are simplified away
- **Map of your spots**, **finds list**, **photo gallery**
- No mushroom data in this milestone — the species catalog, learning features and AI recognition come later

## Design

The design reference is a static board produced with OpenDesign: open [`design/index.html`](design/index.html) in a browser — all screens side by side in mobile frames (fonts and photos included, works offline). The extraction pipeline note: the board is synced from the OpenDesign workspace whenever it evolves.

## Tech stack

| Concern | Choice |
|---|---|
| Framework | Flutter (single codebase, Android + iOS) |
| State management | Riverpod |
| Local database | Drift (SQLite), migrations from day one |
| Map | flutter_map + OpenStreetMap tiles (loaded on demand, no API key) |
| Photos | Files on disk (app documents), metadata in SQLite |
| Location | geolocator + EXIF GPS parsing from gallery photos |
| Localization | Flutter `gen-l10n` (English & French) |

## Getting started

Prerequisites: the [Flutter SDK](https://docs.flutter.dev/get-started/install) (any recent stable).

```bash
cd app
flutter pub get
flutter run          # on a connected device or emulator
```

## Quality gates

```bash
flutter analyze      # must report no issues
flutter test         # data layer, geometry ops, shell
```

Codegen (Drift database classes, localization) is triggered automatically by `flutter run` / `flutter test`. To force it:

```bash
dart run build_runner build --delete-conflicting-outputs
flutter gen-l10n
```

## CI / CD

Forgejo Actions run on this repository ([workflows](.forgejo/workflows/)):

- **CI** — on every push/PR to `main`: `flutter analyze --fatal-infos` + `flutter test` ([workflow](.forgejo/workflows/ci.yml))
- **Release** — pushing a tag `v*` builds the release Android APK and attaches it to a **draft Forgejo release** for review ([workflow](.forgejo/workflows/release.yml)). iOS builds need a Mac (`flutter build ipa`) — no macOS runner

```bash
git tag v0.1.0 && git push origin v0.1.0   # → draft release with APK
```

## Project structure

```
app/
├── lib/
│   ├── app/            # app shell (tab navigation)
│   ├── core/
│   │   ├── geometry/   # spot shapes: containment / overlap / covering ops
│   │   ├── theme/      # design system (forest palette, Fraunces + Nunito Sans)
│   │   └── utils/      # EXIF GPS parsing, haversine, ids
│   ├── data/
│   │   ├── db/         # Drift schema: species, spots, spot parts & vertices, finds, photos
│   │   └── repositories/
│   ├── features/       # one folder per screen (home, finds, record, map, gallery)
│   ├── l10n/           # app_en.arb / app_fr.arb + generated classes
│   └── shared/widgets/ # tab bar, icons extracted from the design board
└── design/             # OpenDesign board + assets (visual source of truth)
```

## Localization

UI strings are English/French via ARB files (`app/lib/l10n/app_en.arb`, `app_fr.arb`). The design board is authored in French, so French is the pixel-reference locale; English is the template language for tooling. The device language picks the app language.

## Roadmap

Features are tracked in [`ROADMAP.md`](ROADMAP.md): milestone 1 (finds & spots), then a flexible pool — species sheets & catalog-backed identification, learning (quizzes), AI photo recognition, backup & sync (export → Nextcloud → backend). The order is deliberately not frozen.
