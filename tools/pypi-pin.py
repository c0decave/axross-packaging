#!/usr/bin/env python3
"""Print a hash-pinned requirement block (every file PyPI has for that release), as uv writes them.

    pypi-pin.py NAME VERSION          e.g.  pypi-pin.py numpy 2.4.6

Used only for the few pins the upstream lock cannot give for an older system Python (numpy 2.5
needs Python >= 3.12; Debian 12 has 3.11). The hashes come from pypi.org over TLS.
"""
import json
import sys
import urllib.request

name, ver = sys.argv[1], sys.argv[2]
with urllib.request.urlopen(f"https://pypi.org/pypi/{name}/{ver}/json", timeout=30) as r:
    files = json.load(r)["urls"]
hashes = sorted({f["digests"]["sha256"] for f in files if not f.get("yanked")})
print(f"{name}=={ver} \\")
print(" \\\n".join(f"    --hash=sha256:{h}" for h in hashes))
