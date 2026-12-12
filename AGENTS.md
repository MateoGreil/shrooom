# Shrooom — agent guide

## Stack

- **App**: Flutter (Android + iOS) in `app/` — Drift (SQLite), Riverpod, flutter_map, `flutter gen-l10n`.
- **Design source of truth**: `design/index.html` (editable OpenDesign board). Implementation contract: `docs/DESIGN-SPEC.md`.

## Conventions

- **Language**: everything in English — code, docs (including `ROADMAP.md`) and commit messages. The only exception is the app itself, which stays French-only for now: its strings live in `app/lib/l10n/app_fr.arb`, and docs may quote them verbatim.
- **Commits**: English message, gitmoji prefix (`📝 docs:`, `🐛 fix:`…) — a hook rejects messages without one.
- **UI strings**: l10n ARB keys only, in `app/lib/l10n/` — never hardcoded strings in widgets.
- **Colors**: `AppColors` tokens only, in `app/lib/core/theme/` — never hardcoded hex values.
- **Comments**: none in code — write self-explanatory code.
- **App icons**: regenerate with `python3 app/tool/regen_icons.py` after changing `app/assets/branding/app-icon.svg` (needs `pip install cairosvg pillow`).

## Working protocol

- **One worktree per task**: `git worktree add .worktrees/<name> <branch>` — ff-merge into `main` when done.
- **Push after each coherent step** (user wants continuous pushes). CI runs on every push (`.forgejo/workflows/ci.yml`) and must stay green.

## Quality gates — run before every push

```bash
(cd app && flutter analyze --fatal-infos && flutter test)
python3 -m unittest discover -s catalogue/tests
```

## Release protocol

The `/skill:release` skill drives this list end to end (publisher script: `tools/release/publish_release.py`). Full list: README § "Releasing a version". Order: bump `version:` in `app/pubspec.yaml` (name AND build number) → commit → tag `vX.Y.Z` → push tag → CI builds the APK → publish the draft Forgejo release → run the "Mirror release" workflow with the tag → check the GitHub Actions "Publish F-Droid repo" run. Release notes (Forgejo and GitHub) and F-Droid changelogs are written in English — quote the app's French labels verbatim when relevant. Catalogue release: review changed edibility statuses, credits and galleries before tagging.

## Deeper reference

- **Tests, Riverpod, Drift patterns**: `CODING_STANDARDS.md`
- **CI workflows**: read `docs/ci-gotchas.md` before touching `.forgejo/workflows/` or `.github/workflows/`
