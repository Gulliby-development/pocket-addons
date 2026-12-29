"""Every addon's TOC names a version, the interface and all of its Lua files, and nothing that is missing."""
import pathlib, re, sys

bad = []


def listed(base, file):
    """The files a TOC or load.xml loads, xml files opened in turn."""
    text = file.read_text(encoding="utf-8-sig")
    if file.suffix == ".toc":
        names = [l.strip() for l in text.splitlines() if l.strip() and not l.startswith("#")]
    else:
        names = re.findall(r'<(?:Script|Include)\s+file="([^"]+)"', text)
    out = set()
    for name in names:
        path = file.parent / name.replace("\\", "/")
        if not path.is_file():
            bad.append(f"{file}: {name} is missing")
            continue
        out.add(path.relative_to(base).as_posix())
        if path.suffix == ".xml" and path.name != "Bindings.xml":
            out |= listed(base, path)
    return out


folders = sorted(p for p in pathlib.Path(".").glob("Pocket*") if p.is_dir())
for folder in folders:
    toc = folder / f"{folder.name}.toc"
    if not toc.is_file():
        bad.append(f"{folder}: no TOC")
        continue
    text = toc.read_text(encoding="utf-8-sig")
    if not re.search(r"^## Interface: 160\d\d\s*$", text, re.M):
        bad.append(f"{toc}: no WoW Forever interface")
    if not re.search(r"^## Version: \d+\.\d+\.\d+\s*$", text, re.M):
        bad.append(f"{toc}: no version x.y.z")
    have = listed(folder, toc)
    for lua in sorted(folder.rglob("*.lua")):
        if lua.relative_to(folder).as_posix() not in have:
            bad.append(f"{lua}: not loaded")
print("\n".join(bad) or f"{len(folders)} addons")
sys.exit(bool(bad) or not folders)
