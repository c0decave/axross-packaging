#!/usr/bin/env python3
"""Write the dependency source tables of the Flathub fact sheet (flathub/facts/*.tsv).

These are plain facts (name, version, URL, sha256) read from Cargo.lock and from the hash-pinned Python locks and
PyPI's JSON API. They are NOT flatpak-builder manifests: the person submitting generates the real source files with
the official tools (flatpak-cargo-generator.py, flatpak-pip-generator) and checks them against these tables.

    tools/flathub-facts.py            (needs network: crates come from Cargo.lock of the tag, files from pypi.org)
"""
import json
import os
import re
import sys
import urllib.request

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "flathub", "facts")
os.makedirs(OUT, exist_ok=True)


def get(url, binary=False):
    req = urllib.request.Request(url, headers={"User-Agent": "flathub-facts"})
    with urllib.request.urlopen(req, timeout=60) as r:
        data = r.read()
    return data if binary else data.decode()


def crates(tag):
    lock = get(f"https://raw.githubusercontent.com/c0decave/axross-amp/{tag}/Cargo.lock")
    rows = []
    for block in lock.split("[[package]]")[1:]:
        name = re.search(r'^name = "([^"]+)"', block, re.M).group(1)
        ver = re.search(r'^version = "([^"]+)"', block, re.M).group(1)
        src = re.search(r'^source = "([^"]+)"', block, re.M)
        chk = re.search(r'^checksum = "([0-9a-f]{64})"', block, re.M)
        if not src or not chk or "registry+https://github.com/rust-lang/crates.io-index" not in src.group(1):
            continue  # the workspace's own crates and git sources have no checksum
        rows.append((name, ver, f"https://static.crates.io/crates/{name}/{name}-{ver}.crate", chk.group(1)))
    return sorted(rows)


def pins(lockfile):
    text = open(lockfile, encoding="utf-8").read()
    return re.findall(r"^([A-Za-z0-9][A-Za-z0-9._-]*)==([^\s;]+)", text, re.M)


def pypi_files(name, ver):
    """The sdist, and the wheels a CPython 3.13 Linux (x86_64 / aarch64) install would take."""
    info = json.loads(get(f"https://pypi.org/pypi/{name}/{ver}/json"))
    sdist, wheels = None, []
    for f in info["urls"]:
        fn = f["filename"]
        if f["packagetype"] == "sdist":
            sdist = (f["url"], f["digests"]["sha256"])
        elif f["packagetype"] == "bdist_wheel":
            tags = fn[:-4].split("-")
            py, plat = tags[-3], tags[-1]
            pure = plat == "any" and ("py3" in py or "cp313" in py)
            native = ("manylinux" in plat or "linux" in plat) and ("x86_64" in plat or "aarch64" in plat) and \
                any(t in py.split(".") for t in ("cp313", "cp39", "cp310", "cp311", "cp312", "py3")) and \
                (tags[-2] in ("cp313", "abi3") or py == "cp313")
            if pure or native:
                wheels.append((fn, f["url"], f["digests"]["sha256"]))
    return sdist, wheels


def write(path, header, rows):
    with open(os.path.join(OUT, path), "w", encoding="utf-8") as fh:
        fh.write("\t".join(header) + "\n")
        for r in rows:
            fh.write("\t".join(r) + "\n")
    print(path, len(rows), "rows")


write("axross-amp-crates-v0.17.1.tsv", ["crate", "version", "url", "sha256"], [list(r) for r in crates("v0.17.1")])

for app, lockfile in (("axross", "axross/pkg/requirements.lock"), ("axross-markdown", "axross-markdown/pkg/requirements.lock")):
    rows = []
    for name, ver in pins(os.path.join(ROOT, lockfile)):
        if name.lower() in ("pyqt6", "pyqt6-qt6", "pyqt6-sip", "pyqt6_sip"):
            rows.append([name, ver, "from the PyQt BaseApp (do not list)", "", "", ""])
            continue
        sdist, wheels = pypi_files(name, ver)
        rows.append([name, ver, sdist[0] if sdist else "(no sdist on PyPI)", sdist[1] if sdist else "",
                     "; ".join(w[1] for w in wheels), "; ".join(w[2] for w in wheels)])
    with open(os.path.join(OUT, f"{app}-requirements-without-pyqt.txt"), "w", encoding="utf-8") as fh:
        fh.write("# Exact pins of the hash-pinned lock, without the PyQt6 packages (the PyQt BaseApp provides PyQt6).\n")
        fh.write("# Input for a generator of your choice; the pins are not hash-checked in this form.\n")
        for name, ver in pins(os.path.join(ROOT, lockfile)):
            if name.lower() not in ("pyqt6", "pyqt6-qt6", "pyqt6-sip", "pyqt6_sip"):
                fh.write(f"{name}=={ver}\n")
    write(f"{app}-python-sources.tsv", ["package", "version", "sdist_url", "sdist_sha256", "cp313_wheel_urls", "wheel_sha256s"], rows)
