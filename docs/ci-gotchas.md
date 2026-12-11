# CI gotchas — Forgejo Actions + fdroidserver

Each entry: **Symptom** → **Cause** → **Fix**. Read before editing any workflow in `.forgejo/workflows/` or `.github/workflows/`.

## F-Droid QR scheme

- **Symptom**: repository URL added from QR is unreachable; client reports cleartext/refused connection.
- **Cause**: `fdroidrepo://` maps to HTTP — Android network security policy blocks cleartext. `fdroidrepos://` maps to HTTPS.
- **Fix**: always `fdroidrepos://` in QR codes and repo URLs.

## Forgejo release-attachment auth

- **Symptom**: `GET /api/v1/attachments/<uuid>` returns 404 although the asset exists and the token is valid.
- **Cause**: this route only answers `Authorization: Bearer <token>`; the `Authorization: token <t>` scheme used by the REST API fails silently here. The job's built-in `GITHUB_TOKEN` additionally cannot read release attachments on this instance.
- **Fix**: download release assets with the `FORGEJOAPITOKEN` secret and a Bearer header (pattern in `mirror-release.yml`).

## Secret names with underscores

- **Symptom**: workflow fails to find a defined secret, or secret creation is rejected.
- **Cause**: this Forgejo rejects underscores in Action secret names.
- **Fix**: camel/upper case without `_` — e.g. `FORGEJOAPITOKEN`.

## Private-repo clone in CI

- **Symptom**: anonymous `git clone https://git.greil.fr/mat/shrooom.git` → 404.
- **Cause**: repository is private; anonymous access is refused.
- **Fix**: inject the job token in the URL: `git clone https://x-access-token:$CI_TOKEN@git.greil.fr/mat/shrooom.git` (pattern in `ci.yml`, with `github.token || secrets.GITHUB_TOKEN` as the value).

## repo_icon resolution (fdroidserver 2.4.4)

- **Symptom**: the published repo shows a QR-code placeholder icon instead of the Shrooom icon.
- **Cause**: `repo_icon` resolves relative to the fdroid working directory (`fdroid/icon.png`), not `fdroid/repo/icons/...`. If absent when `fdroid update` runs, fdroidserver writes the placeholder.
- **Fix**: place the icon at the working-dir-relative path BEFORE `fdroid update`.

## Pinned tooling (fdroidserver 2.4.4 + androguard 4.1.3)

- **Symptom**: newer androguard crashes parsing APKs that carry both v2 and v3 signatures.
- **Fix**: pin `fdroidserver==2.4.4` and `androguard==4.1.3`.
- **Silence debug logs**: `from loguru import logger; logger.remove()`.
- **Launcher icon extraction**: `apk.get_app_icon()` may return the adaptive-icon XML (binary AXML) instead of a PNG path — extract PNGs from the APK via `zipfile` by PNG magic + pixel size; resource names are obfuscated (`res/o-.png`).

## JDK 21 required

- **Symptom**: Android release build fails in `lintVitalRelease`.
- **Cause**: AGP 9.3.1 crashes on JDK 17.
- **Fix**: build with JDK 21.

## App project in a subdirectory

- **Symptom**: workflow steps fail to find `pubspec.yaml` / build files.
- **Cause**: the Flutter project lives in `app/`, not the repo root; cloning into the workspace itself once caused double-nesting (`repo/repo/app`).
- **Fix**: clone into a neutral dir (`repo/`), then `cd repo/app`.
