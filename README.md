# 🍄 Shrooom

[![CI](https://git.greil.fr/mat/shrooom/actions/workflows/ci.yml/badge.svg?branch=main)](https://git.greil.fr/mat/shrooom/actions?workflow=ci)

A mushroom-foraging companion app: record your finds, map your spots, keep your photos — and eventually learn to recognize species.

Built with Flutter, **fully offline** in its first milestone: all data (finds, spots, photos) lives on the device. A progressive path to online is planned (local backup export → auto-sync via Nextcloud → cloud backend). See [`ROADMAP.md`](ROADMAP.md) *(in French — the living product document)*.

## Find logging, spots & species catalogue

- **Record a find** in three steps: photo (optional) → select a species from the catalogue → location. Multiple geotagged photos provide removable pin points, a minimum enclosing circle, or a convex-hull area; a single photo or the current position keeps the manual editor. When the Android system Photo Picker is used, Shrooom requests location metadata and ignores redacted or invalid GPS tags.
- **One species per spot**: a spot belongs to one species and can hold several harvests of that species; spots of different species may overlap without merging
- **Spots are geometric shapes**: a point, a circle, or a polygon area — and a spot can hold several parts (e.g. circle + area)
- **Automatic merging**: saving a shape that overlaps an existing spot of the same species merges into it (as an extra part); overlapping several same-species spots merges them together; otherwise a new spot is created. After every save, parts fully covered by another part are simplified away
- **Map of your spots**, **finds list**, **photo gallery**
- **Offline catalogue** under **Champignons → Espèces**, with searchable French and scientific names, favorites, season and edibility filters, and source credits. See [catalogue/README.md](catalogue/README.md) for the maintainer-side sync.
- **Backup and restore** from the Home settings action: export finds, spots, favorites and photo bytes to a versioned ZIP file, then import it on another install. The merge keeps existing data, skips identical rows and preserves conflicting versions as deterministic copies.

## Backup and restore

Open **Accueil → Données**. **Exporter une sauvegarde** uses the system save dialog; **Importer une sauvegarde** uses the system open dialog and asks for confirmation before merging.

Format version 1 contains every Drift table and every referenced photo. Import is idempotent for the same file, unions favorites, restores missing photo files and checks foreign keys before committing. New photo files are written without overwriting existing files; if the database transaction fails, files written by that import are removed. The ZIP and its photo payloads are held in memory, so very large photo libraries can require significant memory.

The first upgrade to the catalogue removes the old free-text species, their harvests and photos, and unnamed spots created from those harvests. Named spots are kept.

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
| Localization | Flutter `gen-l10n` (French only) |

## Getting started

Prerequisites: the [Flutter SDK](https://docs.flutter.dev/get-started/install) (any recent stable).

```bash
cd app
flutter pub get
flutter run          # on a connected device or emulator
```

## Quality gates

```bash
(cd app && flutter analyze --fatal-infos && flutter test)
python3 -m pip install -r catalogue/requirements.txt
python3 -m unittest discover -s catalogue/tests
```

Codegen (Drift database classes, localization) is triggered automatically by `flutter run` / `flutter test`. To force it:

```bash
dart run build_runner build --delete-conflicting-outputs
flutter gen-l10n
```

## CI / CD

[`git.greil.fr/mat/shrooom`](https://git.greil.fr/mat/shrooom) (Forgejo) is the source of truth. [`github.com/MateoGreil/shrooom`](https://github.com/MateoGreil/shrooom) is a public read-only mirror that hosts the GitHub releases and the F-Droid repository on GitHub Pages.

Forgejo Actions ([workflows](.forgejo/workflows/)):

- **CI** — on every push/PR to `main`: Flutter analysis and tests, YAML validation, and Python catalogue/bundle tests ([workflow](.forgejo/workflows/ci.yml))
- **Release** — pushing a tag `v*` checks that the tag equals `v<versionName>` from `app/pubspec.yaml`, builds the release APK signed with the Shrooom release key, verifies the signing certificate, and attaches `shrooom-<tag>.apk` to a **draft Forgejo release** ([workflow](.forgejo/workflows/release.yml)). iOS builds need a Mac (`flutter build ipa`) — no macOS runner
- **Mirror release** — manual (`workflow_dispatch`, input `tag`): refuses draft releases, downloads the APK of the published Forgejo release, pushes the tag to GitHub, creates or updates the GitHub release with the APK (idempotent, safe to re-run), then sends a `fdroid-publish` `repository_dispatch` to the mirror ([workflow](.forgejo/workflows/mirror-release.yml))

GitHub Actions on the mirror ([workflow](.github/workflows/publish-fdroid.yml)):

- **Publish F-Droid repo** — on `fdroid-publish` (or manual dispatch): downloads the APKs of the 5 latest GitHub releases, rebuilds and signs the F-Droid index from scratch with `fdroidserver` (2.4.4 + androguard 4.1.3, pinned), and deploys it to GitHub Pages under `/fdroid/repo`. Stateless: every run rebuilds everything, no branch or history accumulates

The Forgejo push mirror (SSH deploy key, sync on commit + every 8h) copies branches and tags to GitHub, and prunes refs that do not exist on Forgejo — which is why Pages is deployed from an Actions artifact rather than a branch. It does not copy releases: that is the job of *Mirror release*.

### Releasing a version

Maintainers can drive this whole list with the `/skill:release` skill; `tools/release/publish_release.py` automates the build wait, APK verification, publish, mirror and F-Droid index check.

Before tagging, run the quality gates (`(cd app && flutter analyze --fatal-infos && flutter test)` and `python3 -m unittest discover -s catalogue/tests`). After a catalogue update, review changes to safety statuses, credits and gallery photos. Mention destructive migrations in both the release notes and the corresponding F-Droid changelog.

1. Update the F-Droid metadata in `.github/workflows/publish-fdroid.yml` — `CurrentVersion`, `CurrentVersionCode`, the `Builds` entry, and `metadata/.../changelogs/<build>.txt` (the changelog is the *What's new* text the F-Droid client shows). Read `docs/ci-gotchas.md` first; the GitHub mirror must carry the edit before the mirror run
2. Bump `version:` in `app/pubspec.yaml` — **both** the name and the build number, e.g. `1.0.0+1` → `1.0.1+2`. The build number is the Android `versionCode`: F-Droid only offers an update when it increases
3. Commit, then tag with the matching name and push: `git tag v1.0.1 && git push origin v1.0.1` — the release build starts
4. Review the release notes (English, the app's French labels quoted verbatim), then launch `tools/release/publish_release.py --tag v1.0.1 --notes-file <notes>`; it waits for the build, verifies the APK, publishes the Forgejo release, dispatches the mirror to GitHub and checks the F-Droid index (`versionCode`, APK SHA-256, `whatsNew`). The script is idempotent — safe to re-run after an interruption
5. The *Publish F-Droid repo* run on GitHub is the last milestone; the F-Droid client picks up the update on its next refresh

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
│   │   ├── catalog/    # offline species catalogue: model, search, favourites, repository
│   │   ├── db/         # Drift schema: species, catalog favourites, spots, finds, photos
│   │   └── repositories/
│   ├── features/       # one folder per screen (home, finds, record, map, catalogue, harvest, species)
│   ├── l10n/           # app_fr.arb + generated classes
│   └── shared/widgets/ # tab bar, icons extracted from the design board
├── assets/catalogue/   # generated species sheets + licensed photos (regenerated by the sync)
catalogue/              # sync pipeline + tests + include/exclude lists (see catalogue/README.md)
design/                 # OpenDesign board + assets (visual source of truth)
```

## Localization

The app is in French, regardless of the device language. Add UI strings to `app/lib/l10n/app_fr.arb` and run `flutter gen-l10n`.

## Roadmap

Features are tracked in [`ROADMAP.md`](ROADMAP.md), including future quizzes, AI photo recognition, and backup and sync. The order is deliberately not frozen.
