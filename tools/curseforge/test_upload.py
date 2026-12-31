import json
import upload as U

conf = json.loads(U.CONFIG.read_text(encoding="utf-8"))
assert set(conf["projects"]) == {"GUI", "Helper", "Neats", "Combat"}
assert U.why_not({}, "t") and U.why_not({"id": 1, "hold": True}, "t") and U.why_not({"id": 1}, None)
assert U.why_not({"id": 1}, "t") is None

rel = lambda tag, **k: {"tag_name": tag, "published_at": "2026-01-01T00:00:00Z", **k}
rels = [rel("GUI-v0.9.0"), rel("GUI-v0.10.0", body="New"), rel("GUI-v1.0.0", draft=True), rel("GUI-v2.0.0", prerelease=True), rel("Neats-v3.0.0"), rel("x")]
assert U.newest(rels, "GUI")["tag_name"] == "GUI-v0.10.0" and U.newest(rels, "Helper") is None

m = U.metadata({"name": "Pocket GUI", "optional": ["auctionator"]}, rels[1], 7)
assert m["displayName"] == "Pocket GUI 0.10.0" and m["changelog"] == "New" and m["gameVersions"] == [7]
assert m["relations"]["projects"] == [{"slug": "auctionator", "type": "optionalDependency"}]
assert "relations" not in U.metadata({"name": "Pocket GUI"}, rels[0], 7)
assert U.game_version([{"id": 7, "name": "1.60.1"}, {"id": 8, "name": "1.60.0"}], "1.60.1") == 7

step = lambda c: {"completed_at": "2026-01-01T10:00:00Z", "steps": [{"name": U.STEP, "conclusion": c}]}
assert U.uploaded_at([step("success")]) == "2026-01-01T10:00:00Z" and U.uploaded_at([step("skipped"), {}]) is None
t = U.calendar.timegm((2026, 1, 1, 10, 20, 0))
assert U.wait_seconds("2026-01-01T10:00:00Z", t) == 2400 and U.wait_seconds("2026-01-01T09:00:00Z", t) == 0 and U.wait_seconds(None, t) == 0
body, kind = U.multipart({"a": 1}, "x.zip", b"\x00zip")
assert body.count(kind.split("=")[1].encode()) == 3 and b"\x00zip" in body

flow = (U.CONFIG.parents[2] / ".github/workflows/curseforge.yml").read_text(encoding="utf-8")
assert "name: " + U.STEP in flow and "run-name: CurseForge ${{ inputs.addon }}" in flow
print("upload: ok")
