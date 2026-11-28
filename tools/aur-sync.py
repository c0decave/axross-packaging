#!/usr/bin/env python3
"""Keep the AUR directories consistent: copy the shared metadata, fill sha256sums, write .SRCINFO.

    tools/aur-sync.py            update every <app>/aur/<pkg>/ in place
    tools/aur-sync.py --check    change nothing, exit 1 if something would change (CI)

makepkg is the authority (CI compares this script's .SRCINFO with `makepkg --printsrcinfo`); this script exists
because the drafting machine has no makepkg. It evaluates the PKGBUILD with bash (our own files, only
assignments and function definitions), downloads the sources to compute their sha256, and writes the
.SRCINFO in makepkg's layout.
"""
import hashlib
import json
import os
import re
import shutil
import subprocess
import sys
import urllib.request

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CACHE = os.path.join(ROOT, ".cache", "aur-sources")
CHECK = "--check" in sys.argv
changed = []

VARS = ["pkgbase", "pkgname", "pkgver", "pkgrel", "epoch", "pkgdesc", "url", "install", "changelog"]
ARRAYS = ["arch", "groups", "license", "checkdepends", "makedepends", "depends", "optdepends", "provides",
          "conflicts", "replaces", "noextract", "options", "backup", "source", "validpgpkeys", "sha256sums"]


def evaluate(pkgbuild):
    code = "source \"$1\"; "
    for n in VARS:
        code += f'printf "%s\\0" "{n}" "${{{n}-}}"; '
    for n in ARRAYS:
        code += f'printf "%s\\0" "ARRAY:{n}" "${{#{n}[@]}}"; for x in "${{{n}[@]}}"; do printf "%s\\0" "$x"; done; '
    out = subprocess.run(["bash", "-c", code, "bash", pkgbuild], capture_output=True, check=True).stdout.split(b"\0")[:-1]
    it = iter(out)
    data = {}
    for tok in it:
        key = tok.decode()
        if key.startswith("ARRAY:"):
            n = int(next(it))
            data[key[6:]] = [next(it).decode() for _ in range(n)]
        else:
            data[key] = next(it).decode()
    return data


def fetch(url):
    os.makedirs(CACHE, exist_ok=True)
    path = os.path.join(CACHE, hashlib.sha256(url.encode()).hexdigest())
    if not os.path.exists(path):
        req = urllib.request.Request(url, headers={"User-Agent": "aur-sync"})
        with urllib.request.urlopen(req, timeout=120) as r, open(path + ".part", "wb") as f:
            shutil.copyfileobj(r, f)
        os.rename(path + ".part", path)
    return path


def sha256(path):
    h = hashlib.sha256()
    with open(path, "rb") as f:
        for chunk in iter(lambda: f.read(1 << 20), b""):
            h.update(chunk)
    return h.hexdigest()


def srcinfo(d):
    base = d["pkgname"]
    lines = [f"pkgbase = {base}"]

    def one(k):
        if d.get(k):
            lines.append(f"\t{k} = {d[k]}")

    for k in ["pkgdesc", "pkgver", "pkgrel", "epoch", "url", "install", "changelog"]:
        one(k)
    for k in ["arch", "groups", "license", "checkdepends", "makedepends", "depends", "optdepends", "provides",
              "conflicts", "replaces", "noextract", "options", "backup", "source", "validpgpkeys", "sha256sums"]:
        for v in d.get(k, []):
            lines.append(f"\t{k} = {v}")
    lines += ["", f"pkgname = {base}", ""]
    return "\n".join(lines)


for app in sorted(os.listdir(ROOT)):
    aurdir = os.path.join(ROOT, app, "aur")
    if not os.path.isdir(aurdir):
        continue
    for pkg in sorted(os.listdir(aurdir)):
        d = os.path.join(aurdir, pkg)
        pkgbuild = os.path.join(d, "PKGBUILD")
        if not os.path.isfile(pkgbuild):
            continue
        meta = os.path.join(ROOT, app, "metadata")
        listed = evaluate(pkgbuild)["source"]
        # 1. the shared metadata files next to the PKGBUILD (AUR repositories must carry the ones it lists)
        for name in sorted(os.listdir(meta)):
            src = os.path.join(meta, name)
            if os.path.isfile(src) and name in listed:
                dst = os.path.join(d, name)
                if not os.path.exists(dst) or open(src, "rb").read() != open(dst, "rb").read():
                    changed.append(dst)
                    if not CHECK:
                        shutil.copyfile(src, dst)
        # 1b. the licence of the packaging itself (the AUR asks for one; 0BSD)
        lic = os.path.join(d, "LICENSE")
        if not os.path.exists(lic) or open(lic).read() != open(os.path.join(ROOT, "aur", "LICENSE")).read():
            changed.append(lic)
            if not CHECK:
                shutil.copyfile(os.path.join(ROOT, "aur", "LICENSE"), lic)
        # 2. sha256sums
        data = evaluate(pkgbuild)
        sums = []
        for entry in data["source"]:
            m = re.match(r"^(?:([^:]+)::)?(.*)$", entry)
            fname, loc = m.group(1), m.group(2)
            if re.match(r"^[a-z]+://", loc):
                sums.append(sha256(fetch(loc)))
            else:
                sums.append(sha256(os.path.join(d, loc)))
        text = open(pkgbuild).read()
        new = re.sub(r"sha256sums=\([^)]*\)", lambda _: "sha256sums=(" + "\n            ".join(f"'{s}'" for s in sums) + ")", text, count=1)
        if new != text:
            changed.append(pkgbuild)
            if not CHECK:
                open(pkgbuild, "w").write(new)
        # 3. .SRCINFO
        data = evaluate(pkgbuild if not CHECK else pkgbuild)
        if CHECK:
            data["sha256sums"] = sums
        info = srcinfo(data)
        path = os.path.join(d, ".SRCINFO")
        if not os.path.exists(path) or open(path).read() != info:
            changed.append(path)
            if not CHECK:
                open(path, "w").write(info)

for c in changed:
    print(("would change " if CHECK else "updated ") + os.path.relpath(c, ROOT))
sys.exit(1 if (CHECK and changed) else 0)
