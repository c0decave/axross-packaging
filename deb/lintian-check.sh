#!/bin/sh
# Run lintian on the given .deb files. Packages that carry a private Python environment (or a prebuilt
# binary) trip checks written for packages built from source: the tags listed in deb/lintian-allowed.txt are
# known and accepted, every other error fails the job. Warnings and info are printed, not fatal.
#   deb/lintian-check.sh dist/*.deb
set -eu
ROOTDIR="$(cd "$(dirname "$0")/.." && pwd)"
log="$(mktemp)"
lintian --version
lintian --info --display-info --tag-display-limit 0 "$@" > "$log" 2>&1 || true
cat "$log"
errors="$(grep '^E: ' "$log" | sed -E 's/^E: [^ ]+( \([a-z]+\))?: ([^ ]+).*/\2/' | sort -u || true)"
bad=""
for tag in $errors; do
    grep -qxF "$tag" "$ROOTDIR/deb/lintian-allowed.txt" || bad="$bad $tag"
done
if [ -n "$bad" ]; then
    grep -E "^E: " "$log" | cut -c1-200 | sort -u | head -40 >&2
    echo "lintian-check: errors that are not in deb/lintian-allowed.txt:$bad" >&2
    rm -f "$log"
    exit 1
fi
rm -f "$log"
echo "lintian-check: no unexpected errors"
