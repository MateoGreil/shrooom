---
name: release
description: Publish a Shrooom release end to end — quality gates, release notes, F-Droid metadata, version bump, tag, build verification, publish, GitHub mirror, F-Droid index. Invoke as /skill:release [X.Y.Z].
disable-model-invocation: true
---

# Release

Arguments: the target version `X.Y.Z` (optional). Without one, read `app/pubspec.yaml`, propose the next patch bump to the user and confirm.

The waiting, verifying, publishing and mirroring all live in `tools/release/publish_release.py`: idempotent, retries network errors, and safe to re-run after any interruption — it never duplicates published state.

## 1. Preflight — done when all six hold

1. Quality gates green: `(cd app && flutter analyze --fatal-infos && flutter test)` and `python3 -m unittest discover -s catalogue/tests`
2. If `app/assets/catalogue` changed since the last tag: safety review done (edibility statuses, credits, galleries — README § "Releasing a version")
3. Build number = previous + 1 — F-Droid only offers an update when the `versionCode` increases
4. Release notes written in English (quote the app's French labels verbatim), saved to `/tmp/shrooom-vX.Y.Z-notes.md`; destructive migrations called out explicitly
5. F-Droid metadata updated in `.github/workflows/publish-fdroid.yml` (read `docs/ci-gotchas.md` first): `CurrentVersion`, `CurrentVersionCode`, the `Builds` entry, and `metadata/.../changelogs/<build>.txt` — this is what shows "What's new" in the F-Droid client
6. The version is confirmed with the user

## 2. Bump and tag — done when the tag is pushed

```bash
git fetch origin && git merge-base --is-ancestor origin/main HEAD
```

If the check fails, rebase onto `origin/main` first — others push to `main` continuously. Then:

1. Edit `version:` in `app/pubspec.yaml` → `X.Y.Z+<build>`
2. Commit `🔖 chore(release): vX.Y.Z+<build>`, push `main`
3. `git tag vX.Y.Z && git push origin vX.Y.Z` — the release build starts

## 3. Publish — done when the script prints `SUMMARY` with `"problems": []`

Launch the publisher detached — the single runner can hold the build for over 30 minutes:

```bash
nohup python3 tools/release/publish_release.py --tag vX.Y.Z \
  --notes-file /tmp/shrooom-vX.Y.Z-notes.md > /tmp/shrooom-publish-vX.Y.Z.log 2>&1 &
```

Poll `tail /tmp/shrooom-publish-vX.Y.Z.log` every few minutes and report each milestone to the user: build done, APK verified, published on Forgejo, mirrored to GitHub, indexed on F-Droid. The script waits for the build, verifies the APK against the release key and the tagged pubspec, publishes the Forgejo release with the notes, dispatches the mirror workflow, waits for the GitHub release and the F-Droid publish run, then checks the index (`versionCode`, APK SHA-256, `whatsNew`).

## When something breaks

- **Release build failed or was cancelled** → check the run page the script prints; a transient runner issue is fixed by re-pushing the tag (`git push origin :refs/tags/vX.Y.Z && git push origin vX.Y.Z`), then re-run the script
- **Script died on a network error** → re-run it; `git.greil.fr` flaps at times and the script resumes from where it stopped
- **`whatsNew` missing from the index** → the F-Droid metadata edit was forgotten or not pushed before tagging; fix `publish-fdroid.yml`, push, re-run the script (it re-dispatches the mirror once)
- **`git.greil.fr` unreachable** → stop, tell the user, wait for their go-ahead, re-run the script

## Reference

- The runner executes one job at a time, FIFO. Re-pushing many old tags queues one doomed build per tag — each fails at draft creation because its release already exists. Leave other people's runs alone; the user cancels via the web UI if needed — `tea` can neither cancel nor rerun runs on this Forgejo
- The mirror workflow runs on `main`, so its commit sha differs from the tag: mirror runs are matched by dispatch time and tag input, never by sha
- Duplicate mirror dispatches are harmless — the workflow creates or updates the release and re-uploads the asset
- The GitHub mirror syncs on commit: a workflow edit must be pushed to `main` before the mirror runs to reach GitHub in time
- `--verify-only` re-checks a published release (build, APK, both releases, index) without mutating anything — use it to audit or to confirm a repaired state
- The app signing key must never change (README § "Signing keys"); the script pins its SHA-256 and refuses any other key
