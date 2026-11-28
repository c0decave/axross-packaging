#!/usr/bin/env python3
"""Which pins of a hash lock have no wheel for the given CPython versions on Linux?

    check-wheels.py LOCK [3.11 3.12 3.13]      (asks pypi.org's JSON API; read-only)

A pin without a matching wheel would be built from its sdist at install time, which needs a compiler
and the build dependencies: the packages are installed with --only-binary except for the pure-Python
sdist-only packages named in the package's build script (see deb/build-env.sh).
"""
import json
import re
import sys
import urllib.request

from packaging.specifiers import SpecifierSet

lock = sys.argv[1]
versions = sys.argv[2:] or ["3.11", "3.12", "3.13"]
pins = re.findall(r"^([A-Za-z0-9][A-Za-z0-9._-]*)==([^\s;]+)", open(lock, encoding="utf-8").read(), re.M)


def ok(fname: str, ver: str, arch: str) -> bool:
    if not fname.endswith(".whl"):
        return False
    tags = fname[:-4].split("-")
    py, abi, plat = tags[-3], tags[-2], tags[-1]
    cp = "cp" + ver.replace(".", "")
    pyok = any(t in (cp, "py3", "py2.py3", "py2.py3".replace(".", "")) or t == "py3" or (t.startswith("cp3") and abi == "abi3" and int(t[2:]) <= int(cp[2:])) for t in py.split("."))
    pyok = pyok or "py3" in py.split(".")
    if not pyok:
        return False
    if plat == "any":
        return True
    return any(p.startswith(("manylinux", "linux")) and (arch in p) for p in plat.split("."))


bad = {}
for name, ver in pins:
    with urllib.request.urlopen(f"https://pypi.org/pypi/{name}/{ver}/json", timeout=30) as r:
        info = json.load(r)
    files = [f["filename"] for f in info["urls"]]
    req = info["info"].get("requires_python") or ""
    for v in versions:
        if req and not SpecifierSet(req).contains(v + ".0"):
            bad.setdefault(f"{name}=={ver}", []).append(f"{v}: Requires-Python {req}")
            continue
        for arch in ("x86_64", "aarch64"):
            if not any(ok(f, v, arch) for f in files):
                bad.setdefault(f"{name}=={ver}", []).append(f"{v}/{arch}")
for k, v in sorted(bad.items()):
    print(k, "no wheel:", ", ".join(v))
print(f"{len(pins)} pins checked, {len(bad)} without a wheel somewhere")
