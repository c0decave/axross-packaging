#!/usr/bin/env python3
"""Cut a hash-pinned sub-lock out of a larger uv/pip-compile lock file.

The big lock (axross: build/requirements-bundle.txt) pins every package and carries the sha256 of
every file PyPI has for that version. The packages ship a subset: this script keeps the root
packages and everything they pull in (read from the "# via" comments), and copies those blocks
unchanged, hashes included. Nothing is resolved or downloaded here, so the hashes stay the ones the
upstream project audited.

    derive-lock.py LOCK ROOTS_FILE > subset.txt     (ROOTS_FILE: one package name per line, # comments)
"""
from __future__ import annotations

import re
import sys


def norm(name: str) -> str:
    return re.sub(r"[-_.]+", "-", name).lower()


def parse(text: str):
    """Blocks of the lock: name -> (header_comment_free text, set of dependents)."""
    blocks: dict[str, tuple[str, set[str]]] = {}
    cur: list[str] = []
    name = None

    def flush():
        if name is not None:
            body = "\n".join(cur).rstrip("\n") + "\n"
            via: set[str] = set()
            m = re.search(r"^    # via(?: (.*))?$((?:\n    #   .*)*)", body, re.M)
            if m:
                if m.group(1):
                    via.add(norm(m.group(1).strip()))
                for line in m.group(2).splitlines():
                    line = line.strip().lstrip("#").strip()
                    if line and not line.startswith("-r "):
                        via.add(norm(line))
            blocks[name] = (body, via)

    for line in text.splitlines():
        m = re.match(r"^([A-Za-z0-9][A-Za-z0-9._-]*)(\[[^\]]*\])?==", line)
        if m:
            flush()
            name, cur = norm(m.group(1)), [line]
        elif name is not None and (line.startswith(" ") or not line.strip()):
            cur.append(line)
        elif name is not None and line.startswith("#"):
            continue
    flush()
    return blocks


def main(argv: list[str]) -> int:
    lock, roots_file = argv[1], argv[2]
    blocks = parse(open(lock, encoding="utf-8").read())
    roots = {norm(x.split("#")[0].strip()) for x in open(roots_file, encoding="utf-8") if x.split("#")[0].strip()}
    missing = sorted(r for r in roots if r not in blocks)
    if missing:
        sys.exit(f"derive-lock: not in the lock: {', '.join(missing)}")
    keep = set(roots)
    grew = True
    while grew:
        grew = False
        for n, (_, via) in blocks.items():
            if n not in keep and via & keep:
                keep.add(n)
                grew = True
    print(f"# Hash-pinned subset of {lock.rsplit('/', 1)[-1]} cut by tools/derive-lock.py from the roots in")
    print(f"# {roots_file.rsplit('/', 1)[-1]}. Hashes are the upstream lock's; do not edit by hand.")
    for n in sorted(keep):
        print(re.sub(r"\n    # via.*\Z", "", blocks[n][0], flags=re.S).rstrip("\n"))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
