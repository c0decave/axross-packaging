#!/bin/sh
# Regenerate python3-requirements.json. requirements.in = the optional backends to ship; the lock is
# resolved for the runtime's Python (cp313) and then turned into a flatpak-builder module.
# Better source for the pins: upstream's reviewed, hashed build/requirements-bundle.txt.
set -eu
uv pip compile requirements.in --python-version 3.13 --python-platform x86_64-manylinux_2_28 \
  --no-header --no-annotate -o requirements.lock
uvx req2flatpak -r requirements.lock -t 313-x86_64 313-aarch64 -o python3-requirements.json
