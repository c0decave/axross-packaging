#!/usr/bin/env python3
"""Merge a lock with an override file: blocks of OVERRIDE replace the same-named ones in LOCK, new ones are added.

    apply-overrides.py LOCK OVERRIDE > merged.txt

For Debian 12 (system Python 3.11) a few pins of the upstream lock need Python >= 3.12; the override
file holds the newest releases that still run on 3.11 (and the backport packages 3.11 needs), with the hashes PyPI publishes (tools/pypi-pin.py).
"""
import re
import sys


def blocks(text):
    out, cur, name = {}, [], None
    for line in text.splitlines():
        m = re.match(r"^([A-Za-z0-9][A-Za-z0-9._-]*)==", line)
        if m:
            if name:
                out[name] = "\n".join(cur)
            name, cur = re.sub(r"[-_.]+", "-", m.group(1)).lower(), [line]
        elif name and line.startswith(" "):
            cur.append(line)
    if name:
        out[name] = "\n".join(cur)
    return out


base, over = blocks(open(sys.argv[1]).read()), blocks(open(sys.argv[2]).read())
base.update(over)
print("# lock with overrides from", sys.argv[2].rsplit("/", 1)[-1])
for n in sorted(base):
    print(base[n])
