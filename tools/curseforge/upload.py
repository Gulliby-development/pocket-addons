"""Upload the newest published release of one addon to its CurseForge project.

    CF_API_TOKEN=... GH_TOKEN=... python3 tools/curseforge/upload.py owner/repo <GUI | Helper | Neats | Combat>

projects.json names the projects. One without an id, or with "hold": true (the owner's word), is not uploaded, and
nothing is without the CF_API_TOKEN secret. Drafts are never read. After a release (FROM_RELEASE=1) a project gets at
most one file an hour: `--wait` prints the seconds to wait, a newer release cancels that wait (curseforge.yml), and a
release that is there already is not sent again. The way of tools/curseforge of Gulli Toolkit. Standard library only.
"""
import calendar
import json
import os
import re
import sys
import time
import urllib.error
import urllib.request
import uuid
from pathlib import Path

CF, GH = "https://wow.curseforge.com", "https://api.github.com"
CONFIG = Path(__file__).with_name("projects.json")
TAG = re.compile(r"^(GUI|Helper|Neats|Combat)-v(\d+\.\d+\.\d+)$")
STEP = "Uploaded to CurseForge"  # the step of curseforge.yml that runs only when a file went up
HOUR = 3600


def read(url, headers, bearer=None, tries=4):
    """A read is tried again after a server error or a dropped connection; a 4xx is an answer."""
    req = urllib.request.Request(url, headers=headers)
    if bearer:  # not sent on: a release file redirects to another host
        req.add_unredirected_header("Authorization", "Bearer " + bearer)
    for n in range(tries):
        try:
            with urllib.request.urlopen(req, timeout=120) as r:
                return r.read()
        except urllib.error.HTTPError as e:
            if e.code < 500 or n == tries - 1:
                raise
        except (urllib.error.URLError, TimeoutError, ConnectionError):
            if n == tries - 1:
                raise
        time.sleep(3 * 2 ** n)


def github(path, accept="application/vnd.github+json"):
    return read(GH + path, {"Accept": accept, "User-Agent": "pocket-addons"}, os.environ.get("GH_TOKEN"))


def newest(releases, addon):
    """The newest published release of this addon: no draft, no pre-release."""
    mine = [r for r in releases if not r.get("draft") and not r.get("prerelease")
            and (m := TAG.match(r.get("tag_name") or "")) and m[1] == addon]
    return max(mine, key=lambda r: [int(x) for x in TAG.match(r["tag_name"])[2].split(".")], default=None)


def why_not(project, token):
    """Why nothing is uploaded for this project, or None."""
    if not project.get("id"):
        return "has no CurseForge project id in projects.json yet"
    if project.get("hold"):
        return "is on hold in projects.json until the owner says so"
    if not token:
        return "waits for the CF_API_TOKEN secret"
    return None


def game_version(versions, name):
    hits = [v["id"] for v in versions if v.get("name") == name]
    if len(hits) != 1:
        raise SystemExit("%d game versions are named %s" % (len(hits), name))
    return hits[0]


def metadata(project, release, version_id):
    meta = {"changelog": release.get("body") or release["tag_name"], "changelogType": "markdown",
            "displayName": "%s %s" % (project["name"], TAG.match(release["tag_name"])[2]),
            "gameVersions": [version_id], "releaseType": "release"}
    links = [{"slug": s, "type": kind + "Dependency"} for kind in ("required", "optional") for s in project.get(kind, [])]
    if links:
        meta["relations"] = {"projects": links}
    return meta


def multipart(meta, name, data):
    b = uuid.uuid4().hex
    head = ('--%s\r\nContent-Disposition: form-data; name="metadata"\r\n\r\n%s\r\n--%s\r\nContent-Disposition: form-data; '
            'name="file"; filename="%s"\r\nContent-Type: application/zip\r\n\r\n' % (b, json.dumps(meta), b, name))
    return head.encode() + data + ("\r\n--%s--\r\n" % b).encode(), "multipart/form-data; boundary=" + b


def uploaded_at(jobs):
    """When a job of these last put a file on CurseForge (ISO time), or None."""
    return max((j.get("completed_at") or "" for j in jobs
                if any(s.get("name") == STEP and s.get("conclusion") == "success" for s in j.get("steps") or [])), default=None)


def last_upload(repo, addon):
    runs = json.loads(github("/repos/%s/actions/workflows/curseforge.yml/runs?per_page=100" % repo))["workflow_runs"]
    for run in runs:  # newest first; the run is named after its addon
        if run.get("display_title") == "CurseForge " + addon:
            at = uploaded_at(json.loads(github("/repos/%s/actions/runs/%d/jobs" % (repo, run["id"])))["jobs"])
            if at:
                return at
    return None


def wait_seconds(last, now):
    return max(0, int(calendar.timegm(time.strptime(last, "%Y-%m-%dT%H:%M:%SZ")) + HOUR - now)) if last else 0


def main(repo, addon, only_wait=False):
    config = json.loads(CONFIG.read_text(encoding="utf-8"))
    project, token = config["projects"][addon], os.environ.get("CF_API_TOKEN")
    reason = why_not(project, token)
    if only_wait:
        print(0 if reason else wait_seconds(last_upload(repo, addon), time.time()))
        return
    if reason:
        print("::notice::%s %s; nothing uploaded." % (project["name"], reason))
        return
    release = newest(json.loads(github("/repos/%s/releases?per_page=100" % repo)), addon)
    if not release:
        print("::notice::%s has no published release yet; nothing uploaded." % project["name"])
        return
    if os.environ.get("FROM_RELEASE") == "1" and (last_upload(repo, addon) or "") >= release["published_at"]:
        print("::notice::%s is on CurseForge already." % release["tag_name"])
        return
    asset = next(a for a in release["assets"] if a["name"].endswith("-forever.zip"))
    data = github("/repos/%s/releases/assets/%d" % (repo, asset["id"]), "application/octet-stream")
    auth = {"X-Api-Token": token, "User-Agent": "pocket-addons"}
    version = game_version(json.loads(read(CF + "/api/game/versions", auth)), config["game_version"])
    body, kind = multipart(metadata(project, release, version), asset["name"], data)
    # Sent once: CurseForge may have taken the file before an error came back.
    url = CF + "/api/projects/%d/upload-file" % project["id"]
    try:
        with urllib.request.urlopen(urllib.request.Request(url, body, {**auth, "Content-Type": kind}), timeout=300) as r:
            print("Uploaded %s as file %s" % (asset["name"], json.loads(r.read()).get("id")))
    except urllib.error.HTTPError as e:
        raise SystemExit("::error::CurseForge refused %s with %d: %s"
                         % (asset["name"], e.code, " ".join(e.read(2000).decode("utf-8", "replace").split())))
    if os.environ.get("GITHUB_OUTPUT"):
        with open(os.environ["GITHUB_OUTPUT"], "a") as f:
            f.write("uploaded=1\n")


if __name__ == "__main__":
    args = [a for a in sys.argv[1:] if a != "--wait"]
    if len(args) != 2:
        raise SystemExit(__doc__)
    main(args[0], args[1], "--wait" in sys.argv)
