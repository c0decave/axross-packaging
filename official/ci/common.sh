# Sourced by the official/ci/*.sh scripts (bash). The release built, and the
# CI-only stand-in for the maintainer placeholder of the packaging files.
VERSION=0.17.5
SDIST=axross_markdown-$VERSION.tar.gz
SDIST_URL=https://files.pythonhosted.org/packages/source/a/axross_markdown/$SDIST
# the same file as on https://github.com/c0decave/axross-markdown/releases/tag/v0.17.5 (SHA256SUMS)
SDIST_SHA256=dcbbce8d60178855229f4f41dc99abe0b2e6f5c5657f0056bda41363aa5a3f80
PLACEHOLDER='MAINTAINER NAME <email>'
CI_MAINTAINER='CI Placeholder <ci-placeholder@users.noreply.github.com>'
REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
BUILDER=builder

fetch_sdist() {   # fetch_sdist DEST
    curl -fsSL --retry 3 -o "$1" "$SDIST_URL"
    echo "$SDIST_SHA256  $1" | sha256sum -c -
}

unplaceholder() {   # unplaceholder FILE...
    sed -i "s|$PLACEHOLDER|$CI_MAINTAINER|g" "$@"
}

ensure_builder() {
    id "$BUILDER" >/dev/null 2>&1 || useradd -m "$BUILDER"
}

as_builder() {   # as_builder COMMAND (a shell string)
    su "$BUILDER" -s /bin/bash -c "$1"
}

annotate() {   # annotate TITLE FILE : each line as a warning annotation (the first 40)
    head -n 40 "$2" | while IFS= read -r line; do
        [ -n "$line" ] && echo "::warning title=$1::$line"
    done
}
