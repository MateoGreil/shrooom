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

## Install via F-Droid

Shrooom is distributed through a self-hosted F-Droid repository served by GitHub Pages. In the [F-Droid](https://f-droid.org/) client:

1. **Settings → Repositories → +** (or open the link below on the phone)
2. Enter `https://mateogreil.github.io/shrooom/fdroid/repo?fingerprint=6ABC5D93E93F54416BA4FB9041E65C60A7191BFBCB74F4B74A2CA19C1392F878`
3. Confirm, refresh, search for **Shrooom** and install — updates then arrive like any other F-Droid app

<p align="center">
  <img src="docs/fdroid-repo-qr.svg" alt="QR code adding the Shrooom F-Droid repository" width="220">
</p>
<p align="center"><em>Scan from the F-Droid client (menu ⋮ → "Scan QR code") to add the repository directly.</em></p>

The client also accepts the short form `https://mateogreil.github.io/shrooom/?fingerprint=6ABC5D93E93F54416BA4FB9041E65C60A7191BFBCB74F4B74A2CA19C1392F878` (it appends `/fdroid/repo` itself). Repository fingerprint (SHA-256): `6ABC5D93E93F54416BA4FB9041E65C60A7191BFBCB74F4B74A2CA19C1392F878`.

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

[`git.greil.fr/mat/shrooom`](https://git.greil.fr/mat/shrooom) (Forgejo) is the source of truth. [`github.com/MateoGreil/shrooom`](https://github.com/MateoGreil/shrooom) is a public read-only mirror that hosts the GitHub releases and the F-Droid repository on GitHub Pages.

Forgejo Actions ([workflows](.forgejo/workflows/)):

- **CI** — on every push/PR to `main`: `flutter analyze --fatal-infos` + `flutter test` ([workflow](.forgejo/workflows/ci.yml))
- **Release** — pushing a tag `v*` checks that the tag equals `v<versionName>` from `app/pubspec.yaml`, builds the release APK signed with the Shrooom release key, verifies the signing certificate, and attaches `shrooom-<tag>.apk` to a **draft Forgejo release** ([workflow](.forgejo/workflows/release.yml)). iOS builds need a Mac (`flutter build ipa`) — no macOS runner
- **Mirror release** — manual (`workflow_dispatch`, input `tag`): refuses draft releases, downloads the APK of the published Forgejo release, pushes the tag to GitHub, creates or updates the GitHub release with the APK (idempotent, safe to re-run), then sends a `fdroid-publish` `repository_dispatch` to the mirror ([workflow](.forgejo/workflows/mirror-release.yml))

GitHub Actions on the mirror ([workflow](.github/workflows/publish-fdroid.yml)):

- **Publish F-Droid repo** — on `fdroid-publish` (or manual dispatch): downloads the APKs of the 5 latest GitHub releases, rebuilds and signs the F-Droid index from scratch with `fdroidserver` (2.4.4 + androguard 4.1.3, pinned), and deploys it to GitHub Pages under `/fdroid/repo`. Stateless: every run rebuilds everything, no branch or history accumulates

The Forgejo push mirror (SSH deploy key, sync on commit + every 8h) copies branches and tags to GitHub, and prunes refs that do not exist on Forgejo — which is why Pages is deployed from an Actions artifact rather than a branch. It does not copy releases: that is the job of *Mirror release*.

### Releasing a version

1. Bump `version:` in `app/pubspec.yaml` — **both** the name and the build number, e.g. `1.0.0+1` → `1.0.1+2`. The build number is the Android `versionCode`: F-Droid only offers an update when it increases
2. Commit, then tag with the matching name and push: `git tag v1.0.1 && git push origin v1.0.1`
3. Review the draft release on Forgejo, then publish it
4. Run **Mirror release** on Forgejo (Actions → *Mirror release to GitHub* → Run workflow, `tag` = `v1.0.1`)
5. Check the *Publish F-Droid repo* run on GitHub; the F-Droid client picks up the update on its next refresh

### Signing keys

- **App signing key** — signs every APK. It must **never change**: an APK signed with another key cannot be installed over an existing install, so losing it means every user has to uninstall and reinstall. Certificate SHA-256: `9b08a3302c1e19563b42675bb05c9d80cd28af23ad089ae927b8c35d691c5d21`
- **F-Droid repository key** — signs the repository index; its fingerprint is the one in the repository URL. Losing it forces users to re-add the repository (app updates themselves keep working)

Both keystores and their passwords live outside the repository (maintainer's local keystore folder, backed up in a password vault) and in CI secrets: Forgejo `ANDROID_KEYSTORE_B64`, `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS`, `ANDROID_KEY_PASSWORD`, `GH_MIRROR_TOKEN`; GitHub `FDROID_REPO_KEYSTORE_B64`, `FDROID_REPO_KEY_ALIAS`, `FDROID_REPO_KEYSTORE_PASS`, `FDROID_REPO_KEY_PASS`.

Local release builds are signed with the release key when `app/android/key.properties` exists (gitignored):

```properties
storeFile=/absolute/path/to/shrooom-release.jks
storePassword=...
keyAlias=shrooom
keyPassword=...
```

Without it, release builds fall back to the debug key, so contributors can still run `flutter build apk --release`. The Android build requires JDK 21 (AGP 9).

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
