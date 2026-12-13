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
review="$work/axross-markdown/review.txt"
if [ -f "$review" ]; then
    cat "$review"
    grep -E '^\[!\]' "$review" > "$work/failed.txt" || true
    annotate fedora-review "$work/failed.txt"
    cp "$review" "$REPO/review.txt"
fi
exit $rc
