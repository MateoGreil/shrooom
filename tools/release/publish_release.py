#!/usr/bin/env python3
import argparse
import hashlib
import json
import os
import re
import subprocess
import sys
import time
import urllib.error
import urllib.request
from datetime import datetime, timezone
from pathlib import Path
from urllib.parse import urlsplit

POLL_SECONDS = 30
NETWORK_ATTEMPTS = 8
NETWORK_BACKOFF_SECONDS = 15


class SameOrigin(urllib.request.HTTPRedirectHandler):
    def __init__(self, origin):
        self.origin = origin
        super().__init__()

    def redirect_request(self, req, fp, code, msg, headers, newurl):
        target = urlsplit(newurl)
        if target.scheme != "https" or target.netloc != self.origin:
            raise RuntimeError(f"refusing to follow a redirect away from {self.origin}: {newurl}")
        return super().redirect_request(req, fp, code, msg, headers, newurl)


def tea_login(name):
    config = Path.home() / "Library/Application Support/tea/config.yml"
    logins = {}
    current = None
    in_logins = False
    for raw in config.read_text().splitlines():
        line = raw.rstrip()
        if not line.strip() or line.lstrip().startswith("#"):
            continue
        if re.fullmatch(r"logins:", line):
            in_logins = True
            continue
        if not in_logins:
            continue
        entry = re.match(r"\s*-\s*name:\s*(.+)$", line)
        if entry:
            current = entry.group(1).strip()
            logins.setdefault(current, {})
            continue
        if current is None:
            continue
        field = re.match(r"\s*(url|token):\s*(\S+)\s*$", line)
        if field:
            logins[current][field.group(1)] = field.group(2)
    if name not in logins:
        raise SystemExit(f"login '{name}' not found in {config}")
    missing = {"url", "token"} - set(logins[name])
    if missing:
        raise SystemExit(f"login '{name}' in {config} lacks {sorted(missing)}")
    return logins[name]


def log(message):
    print(message, flush=True)


def parse_pubspec(text, source):
    match = re.search(r"^version:\s*(\d+\.\d+\.\d+)\+(\d+)\s*$", text, re.M)
    if not match:
        raise SystemExit(f"no 'version: X.Y.Z+N' line found in {source}")
    return match.group(1), int(match.group(2))


def run_output(args, env):
    result = subprocess.run(args, capture_output=True, text=True, env=env)
    if result.returncode != 0:
        raise SystemExit(f"command failed ({result.returncode}): {' '.join(args)}\n{result.stderr}")
    return result.stdout


def parse_iso(value):
    return datetime.fromisoformat(value.replace("Z", "+00:00"))


def wait_for(check, timeout_seconds, poll, describe):
    deadline = time.monotonic() + timeout_seconds
    while time.monotonic() < deadline:
        result = check()
        if result is not None:
            return result
        time.sleep(poll)
    raise SystemExit(f"timed out waiting for {describe}")


class Forgejo:
    def __init__(self, base, token):
        self.base = base.rstrip("/")
        self.token = token
        origin = urlsplit(self.base).netloc
        self.opener = urllib.request.build_opener(SameOrigin(origin))

    def request(self, method, url, data=None, headers=None, timeout=28, attempts=NETWORK_ATTEMPTS):
        base_headers = {"Authorization": f"token {self.token}"}
        if headers:
            base_headers.update(headers)
        last_error = None
        for attempt in range(attempts):
            req = urllib.request.Request(url, data=data, method=method, headers=base_headers)
            try:
                with self.opener.open(req, timeout=timeout) as response:
                    return response.status, response.read()
            except urllib.error.HTTPError as err:
                if 500 <= err.code <= 599 and attempt < attempts - 1:
                    last_error = err
                else:
                    raise
            except (urllib.error.URLError, TimeoutError, ConnectionError) as err:
                last_error = err
            if attempt < attempts - 1:
                log(f"network hiccup ({last_error}), retrying in {NETWORK_BACKOFF_SECONDS}s")
                time.sleep(NETWORK_BACKOFF_SECONDS)
        raise last_error

    def json(self, method, url, payload=None):
        data = json.dumps(payload).encode() if payload is not None else None
        headers = {"Content-Type": "application/json"} if data else None
        _, body = self.request(method, url, data=data, headers=headers)
        return json.loads(body) if body else None


def github_get(url):
    req = urllib.request.Request(url, headers={"Accept": "application/vnd.github+json"})
    with urllib.request.urlopen(req, timeout=20) as response:
        return json.load(response)


class ReleasePipeline:
    def __init__(self, args):
        self.args = args
        login = {"url": args.url, "token": args.token}
        if not (args.url and args.token):
            login = tea_login(args.login)
            login.update({k: v for k, v in {"url": args.url, "token": args.token}.items() if v})
        self.forgejo = Forgejo(login["url"], login["token"])
        self.api = f"{login['url'].rstrip('/')}/api/v1/repos/{args.repo}"
        self.version, self.build = parse_pubspec(
            run_output(["git", "-C", args.repo_dir, "show", f"{args.tag}:{args.pubspec}"], None),
            f"{args.tag}:{args.pubspec}")
        self.apk_name = f"shrooom-v{self.version}.apk"
        self.notes = Path(args.notes_file).read_text() if args.notes_file else None
        self.state_path = Path(f"/tmp/shrooom-release-{args.tag}.json")
        self.state = json.loads(self.state_path.read_text()) if self.state_path.exists() else {}
        self.tag_sha = run_output(["git", "-C", args.repo_dir, "rev-parse", f"{args.tag}^{{commit}}"], None).strip()
        self.mirror_dispatched_at = None

    def save_state(self, **fields):
        self.state.update(fields)
        self.state_path.write_text(json.dumps(self.state))

    def runs(self):
        return self.forgejo.json("GET", f"{self.api}/actions/runs?limit=50")["workflow_runs"]

    def release_run(self):
        matching = [r for r in self.runs()
                     if r["workflow_id"] == "release.yml"
                     and r["prettyref"] == self.args.tag
                     and r["commit_sha"] == self.tag_sha]
        return matching[0] if matching else None

    def wait_release_build(self):
        log(f"waiting for the release.yml build of {self.args.tag} (single runner, the queue can be long)")

        def check():
            run = self.release_run()
            if run is None:
                return None
            if run["status"] == "success":
                return run
            if run["status"] in ("failure", "cancelled"):
                raise SystemExit(f"release build for {self.args.tag} ended as {run['status']}: {run['html_url']}")
            return None
        run = wait_for(check, self.args.timeout_minutes * 60, POLL_SECONDS, "the release build")
        log(f"release build succeeded: {run['html_url']}")

    def find_release(self):
        for release in self.forgejo.json("GET", f"{self.api}/releases?limit=50"):
            if release.get("tag_name") == self.args.tag:
                return release
        return None

    def wait_release(self):
        release = wait_for(self.find_release, 15 * 60, POLL_SECONDS, f"the draft release {self.args.tag}")
        asset = next((a for a in release.get("assets", []) if a["name"] == self.apk_name), None)
        if not asset:
            raise SystemExit(f"release {self.args.tag} has no asset {self.apk_name}")
        log(f"release found (draft={release['draft']}), asset {asset['name']} ({asset['size']:,} bytes)")
        return release, asset

    def verify_apk(self, asset):
        cached = self.state.get("apk", {})
        if cached.get("size") == asset["size"] and cached.get("sha256"):
            log(f"APK already verified in a previous run: SHA-256 {cached['sha256']}")
            return cached["sha256"]
        apk_path = Path(f"/tmp/{self.apk_name}")
        for attempt in range(4):
            try:
                _, body = self.forgejo.request("GET", asset["browser_download_url"], timeout=180, attempts=1)
                apk_path.write_bytes(body)
            except (urllib.error.URLError, TimeoutError, ConnectionError) as err:
                log(f"download interrupted ({err}), retrying")
                time.sleep(20)
                continue
            if apk_path.stat().st_size == asset["size"]:
                break
            log(f"download truncated ({apk_path.stat().st_size:,} != {asset['size']:,} bytes), retrying")
            time.sleep(20)
        else:
            raise SystemExit("could not download the APK asset completely")
        env = dict(os.environ)
        default_java = Path("/opt/homebrew/opt/openjdk@21/libexec/openjdk.jdk/Contents/Home")
        if not env.get("JAVA_HOME") and default_java.exists():
            env["JAVA_HOME"] = str(default_java)
            env["PATH"] = f"{default_java}/bin:" + env.get("PATH", "")
        certs = run_output([str(self.args.sdk / "apksigner"), "verify", "--print-certs", str(apk_path)], env)
        digest = re.search(r"certificate SHA-256 digest: ([0-9a-f]{64})", certs)
        if not digest:
            raise SystemExit("apksigner produced no certificate digest")
        if digest.group(1) != self.args.cert_sha256:
            raise SystemExit(f"APK signed by the wrong key: {digest.group(1)}")
        badging = run_output([str(self.args.sdk / "aapt2"), "dump", "badging", str(apk_path)], env)
        package = re.search(r"package: name='([^']+)' versionCode='(\d+)' versionName='([^']+)'", badging)
        if not package:
            raise SystemExit("aapt2 produced no package line")
        _, code, name = package.groups()
        if name != self.version or code != str(self.build):
            raise SystemExit(f"APK is {name}+{code}, expected {self.version}+{self.build}")
        hasher = hashlib.sha256()
        with apk_path.open("rb") as f:
            for chunk in iter(lambda: f.read(1 << 20), b""):
                hasher.update(chunk)
        sha256 = hasher.hexdigest()
        log(f"APK verified: {self.version}+{self.build}, release key OK, SHA-256 {sha256}")
        self.save_state(apk={"size": asset["size"], "sha256": sha256})
        return sha256

    def publish_release(self, release):
        if not release["draft"]:
            log("release already published on Forgejo")
            if self.notes is not None and (release.get("body") or "") != self.notes:
                self.forgejo.json("PATCH", f"{self.api}/releases/{release['id']}", {"body": self.notes})
                log("release notes updated")
            return
        payload = {"draft": False, "prerelease": False}
        if self.notes is not None:
            payload["body"] = self.notes
        self.forgejo.json("PATCH", f"{self.api}/releases/{release['id']}", payload)
        log("release published on Forgejo")

    def github_release(self):
        try:
            return github_get(f"https://api.github.com/repos/{self.args.gh_repo}/releases/tags/{self.args.tag}")
        except urllib.error.HTTPError as err:
            if err.code == 404:
                return None
            raise

    def has_asset(self, release):
        return bool(release) and any(a["name"] == self.apk_name for a in release.get("assets", []))

    def dispatch_mirror(self):
        self.forgejo.json("POST", f"{self.api}/actions/workflows/mirror-release.yml/dispatches",
                          {"ref": "main", "inputs": {"tag": self.args.tag}})
        self.mirror_dispatched_at = datetime.now(timezone.utc)
        log(f"mirror-release dispatched for {self.args.tag}")

    def wait_mirror(self, since):
        def check():
            matching = []
            for run in self.runs():
                if run["workflow_id"] != "mirror-release.yml" or run.get("trigger_event") != "workflow_dispatch":
                    continue
                try:
                    inputs = json.loads(run.get("event_payload") or "{}").get("inputs", {})
                except json.JSONDecodeError:
                    continue
                if inputs.get("tag") != self.args.tag or not run.get("started"):
                    continue
                if parse_iso(run["started"]) < since:
                    continue
                matching.append(run)
            if not matching:
                return None
            newest = matching[0]
            if newest["status"] == "success":
                return newest
            if newest["status"] in ("failure", "cancelled"):
                raise SystemExit(f"mirror run for {self.args.tag} ended as {newest['status']}: {newest['html_url']}")
            return None
        run = wait_for(check, 20 * 60, 15, "the mirror-release run")
        log(f"mirror run succeeded: {run['html_url']}")

    def wait_github_release(self):
        def check():
            release = self.github_release()
            if release and not release["draft"] and self.has_asset(release):
                return release
            return None
        release = wait_for(check, 20 * 60, POLL_SECONDS, f"the GitHub release {self.args.tag}")
        asset = next(a for a in release["assets"] if a["name"] == self.apk_name)
        log(f"GitHub release live with {asset['name']} ({asset['size']:,} bytes)")
        return release

    def fdroid_run(self, since):
        runs = github_get(
            f"https://api.github.com/repos/{self.args.gh_repo}"
            f"/actions/workflows/publish-fdroid.yml/runs?per_page=20")["workflow_runs"]
        matching = [r for r in runs
                    if r["event"] == "repository_dispatch"
                    and parse_iso(r["created_at"]).timestamp() >= since.timestamp() - 60]
        return matching[0] if matching else None

    def ensure_fdroid(self, github_release):
        published_at = parse_iso(github_release["published_at"])
        for attempt in (1, 2):
            run = self.fdroid_run(published_at)
            if run is None:
                if attempt == 1:
                    log("no F-Droid run after the mirror — re-dispatching the mirror once")
                    self.dispatch_mirror()
                    self.wait_mirror(self.mirror_dispatched_at)
                    github_release = self.wait_github_release()
                    published_at = parse_iso(github_release["published_at"])
                    continue
                raise SystemExit("no Publish F-Droid repo run appeared after the mirror")
            if run["status"] == "completed" and run["conclusion"] == "success":
                log(f"F-Droid publish run succeeded: {run['html_url']}")
                return
            if run["status"] == "completed":
                if attempt == 1:
                    log(f"F-Droid run failed ({run['html_url']}) — re-dispatching the mirror once")
                    self.dispatch_mirror()
                    self.wait_mirror(self.mirror_dispatched_at)
                    github_release = self.wait_github_release()
                    published_at = parse_iso(github_release["published_at"])
                    continue
                raise SystemExit(f"Publish F-Droid repo run failed twice: {run['html_url']}")
            def check(current=run):
                fresh = self.fdroid_run(published_at)
                if fresh is None:
                    return None
                if fresh["status"] != "completed":
                    return None
                if fresh["conclusion"] == "success":
                    return fresh
                raise SystemExit(f"Publish F-Droid repo run failed: {fresh['html_url']}")
            fresh = wait_for(check, 15 * 60, 20, "the Publish F-Droid repo run")
            log(f"F-Droid publish run succeeded: {fresh['html_url']}")
            return

    def fdroid_index_entry(self):
        index = github_get(f"{self.args.fdroid_index}?t={int(time.time())}")
        versions = index["packages"]["fr.greil.shrooom"]["versions"]
        for entry in versions.values():
            if str(entry.get("manifest", {}).get("versionCode")) == str(self.build):
                return entry
        return None

    def index_problems(self, sha256):
        entry = self.fdroid_index_entry()
        if entry is None:
            return [f"versionCode {self.build} missing from the F-Droid index"]
        problems = []
        manifest = entry.get("manifest", {})
        if manifest.get("versionName") != self.version:
            problems.append(f"index versionName is {manifest.get('versionName')}, expected {self.version}")
        if entry.get("file", {}).get("sha256") != sha256:
            problems.append(f"index sha256 {entry.get('file', {}).get('sha256')} != verified APK {sha256}")
        if not entry.get("whatsNew"):
            problems.append("no whatsNew in the index: fix CurrentVersionCode/Builds and the changelog file "
                            "in publish-fdroid.yml, push, then re-run this script")
        return problems

    def check_published(self, release, sha256):
        problems = []
        if release["draft"]:
            problems.append("the Forgejo release is still a draft")
        github = self.github_release()
        if github is None or github["draft"]:
            problems.append("no published GitHub release")
        elif not self.has_asset(github):
            problems.append(f"the GitHub release lacks {self.apk_name}")
        problems.extend(self.index_problems(sha256))
        return problems

    def run(self):
        self.wait_release_build()
        release, asset = self.wait_release()
        sha256 = self.verify_apk(asset)
        if self.args.verify_only:
            problems = self.check_published(release, sha256)
            self.summarize(problems, sha256, verify_only=True)
            return
        self.publish_release(release)
        if self.github_release() and self.has_asset(self.github_release()):
            log("GitHub release already exists — mirror already ran")
        else:
            self.dispatch_mirror()
            self.wait_mirror(self.mirror_dispatched_at)
        github_release = self.wait_github_release()
        self.ensure_fdroid(github_release)
        problems = self.index_problems(sha256)
        self.summarize(problems, sha256)

    def summarize(self, problems, sha256, verify_only=False):
        summary = {
            "mode": "verify-only" if verify_only else "publish",
            "tag": self.args.tag,
            "version": f"{self.version}+{self.build}",
            "apk": self.apk_name,
            "apk_sha256": sha256,
            "forgejo_release": f"{self.forgejo.base}/{self.args.repo}/releases/tag/{self.args.tag}",
            "github_release": f"https://github.com/{self.args.gh_repo}/releases/tag/{self.args.tag}",
            "fdroid_index": self.args.fdroid_index,
            "problems": problems,
        }
        log("SUMMARY " + json.dumps(summary, ensure_ascii=False))
        if problems:
            raise SystemExit(f"release pipeline finished with {len(problems)} problem(s): {'; '.join(problems)}")


def main():
    parser = argparse.ArgumentParser(description="Wait for, verify, publish and mirror a Shrooom release")
    parser.add_argument("--tag", required=True, help="release tag, e.g. v1.1.2")
    parser.add_argument("--notes-file", help="release notes applied to the Forgejo release")
    parser.add_argument("--repo", default="mat/shrooom")
    parser.add_argument("--gh-repo", default="MateoGreil/shrooom")
    parser.add_argument("--repo-dir", default=".", help="checkout containing the tag")
    parser.add_argument("--pubspec", default="app/pubspec.yaml")
    parser.add_argument("--login", default="greil", help="login name in the tea config")
    parser.add_argument("--url", help="Forgejo base URL (defaults to the tea login)")
    parser.add_argument("--token", help="Forgejo API token (defaults to the tea login)")
    parser.add_argument("--cert-sha256", default="9b08a3302c1e19563b42675bb05c9d80cd28af23ad089ae927b8c35d691c5d21")
    parser.add_argument("--sdk", type=Path, default=Path("/opt/homebrew/share/android-commandlinetools/build-tools/36.0.0"))
    parser.add_argument("--fdroid-index", default="https://mateogreil.github.io/shrooom/fdroid/repo/index-v2.json")
    parser.add_argument("--timeout-minutes", type=int, default=150, help="release build wait budget")
    parser.add_argument("--verify-only", action="store_true", help="check a published release without mutating anything")
    args = parser.parse_args()
    if args.notes_file and args.verify_only:
        parser.error("--verify-only does not publish notes; drop one of the two")
    ReleasePipeline(args).run()


if __name__ == "__main__":
    main()
