#!/bin/bash
# fedora-review (the package review checklist, built in mock) on the source RPM
# of the fedora job: official/ci/fedora-review.sh SRPM-DIR
# Needs a privileged fedora:rawhide container (mock). Output: review.txt.
set -euo pipefail
. "$(dirname "$0")/common.sh"
SRPM="$(find "${1:?srpm dir}" -name "axross-markdown-*.src.rpm" | head -n 1)"
dnf -y -q upgrade --refresh
dnf -y -q --setopt=install_weak_deps=False install fedora-review mock shadow-utils rpm-build
ensure_builder
usermod -a -G mock "$BUILDER"
work=/home/$BUILDER/review
rm -rf "$work"; mkdir -p "$work"
cp "$SRPM" "$work/"
cp "$REPO/official/fedora/axross-markdown/axross-markdown.spec" "$work/"
unplaceholder "$work/axross-markdown.spec"
chown -R "$BUILDER" "$work"
rc=0
as_builder "cd '$work' && fedora-review -v -n axross-markdown -m fedora-rawhide-x86_64 \
    --mock-options='--no-cleanup-after --no-clean --isolation=simple --config-opts=use_bootstrap_image=False'" || rc=$?
review="$(find "$work" -name review.txt | head -n 1)"
if [ -z "$review" ]; then
    echo "::error title=fedora-review::no review.txt (exit $rc); files: $(cd "$work" && find . -maxdepth 2 | head -n 30 | tr '\n' ' ')"
    exit 1
fi
cat "$review"
cp "$review" "$REPO/review.txt"
grep -E '^\[!\]' "$review" > "$work/failed.txt" || true
annotate "fedora-review [!]" "$work/failed.txt"
echo "::notice title=fedora-review::$(grep -c '^\[!\]' "$review") [!], $(grep -c '^\[?\]' "$review") [?], $(grep -c '^\[x\]' "$review") [x]; exit $rc"
# rpmlint as fedora-review ran it (on the mock build)
sed -n '/^Rpmlint$/,/^$/p; /checks have been run/p' "$review" | grep -E ': [EW]: |checks have been run' > "$work/rpmlint.txt" || true
annotate "fedora-review rpmlint" "$work/rpmlint.txt"
exit $rc
