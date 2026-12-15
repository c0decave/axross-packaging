# Sourced by the official/ci/*.sh scripts (bash) after they set PKG: the release
# built, and the CI-only stand-in for the maintainer placeholder of the packaging files.
case "${PKG:?PKG: axross-markdown, axross or python-smbprotocol}" in
axross-markdown)
    VERSION=0.17.6
    # PyPI does not have 0.17.6 yet (upload is the lead's): the release asset on GitHub; switch back to
    # https://files.pythonhosted.org/packages/source/a/axross_markdown/axross_markdown-$VERSION.tar.gz after the upload
    SDIST_URL=https://github.com/c0decave/axross-markdown/releases/download/v$VERSION/axross_markdown-$VERSION.tar.gz
    # the same file as in https://github.com/c0decave/axross-markdown/releases/tag/v0.17.6 (SHA256SUMS)
    SDIST_SHA256=6dee61e85cc72ef753e3485accee304972a489e7cef4007aa7d10c6f168821f3
    TOPDIR=axross_markdown-$VERSION
    ;;
axross)
    VERSION=0.15.189
    SDIST_URL=https://files.pythonhosted.org/packages/source/a/axross/axross-$VERSION.tar.gz
    # the same file as on https://github.com/c0decave/axross/releases/tag/v0.15.189 (SHA256SUMS)
    SDIST_SHA256=dac1ee2fa549cbd69a5028fc008725e07d0f5e25f51eff640f8acce7a6a75842
    TOPDIR=axross-$VERSION
    ;;
python-smbprotocol)
    # Debian only (Fedora and openSUSE have it). The tag's tarball: the sdist lacks
    # tests/conftest.py. Reviewed 2026-12-14: MIT, pure Python, same src/ as the sdist
    # (sha256 bcc27edf...4731c on PyPI), released 2026-07-07.
    VERSION=1.17.0
    SDIST_URL=https://github.com/jborean93/smbprotocol/archive/refs/tags/v$VERSION.tar.gz
    SDIST_SHA256=70e443f6f18e4575bf43896d0a725120359611d09713217168f77c79a471d14a
    TOPDIR=smbprotocol-$VERSION
    ;;
*)
    echo "unknown package $PKG" >&2; exit 2 ;;
esac
SDIST=${SDIST_URL##*/}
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
