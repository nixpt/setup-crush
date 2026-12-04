#!/usr/bin/env bash
# setup-crush: install a pinned Crush release (crush-run, crush-pkg, crushc, ...).
#
#   install.sh <version> <install-root> [sha256]
#
# Downloads crush-<version>-<target>.tar.gz and SHA256SUMS from the nixpt/crush-ast
# release v<version>, verifies the tarball against SHA256SUMS (and against
# <sha256> when given), and unpacks it to <install-root>/<version>/bin.
# Prints the bin directory on the last line of stdout. Re-running with an
# already-installed version only re-checks the binaries.
set -euo pipefail

VERSION="${1:?usage: install.sh <version> <install-root> [sha256]}"
ROOT="${2:?usage: install.sh <version> <install-root> [sha256]}"
PIN_SHA="${3:-}"
REPO="${CRUSH_RELEASE_REPO:-nixpt/crush-ast}"
BASE="${CRUSH_RELEASE_BASE:-https://github.com/$REPO/releases/download}"

VERSION="${VERSION#v}"
if ! [[ "$VERSION" =~ ^[0-9]+\.[0-9]+\.[0-9]+([-+][0-9A-Za-z.-]+)?$ ]]; then
    echo "setup-crush: version must look like 0.13.0, got '$VERSION'" >&2
    exit 2
fi

case "$(uname -s)-$(uname -m)" in
    Linux-x86_64) TARGET="x86_64-unknown-linux-gnu" ;;
    *)
        echo "setup-crush: crush $VERSION has no prebuilt binaries for $(uname -s)-$(uname -m); releases ship x86_64-unknown-linux-gnu only" >&2
        exit 2
        ;;
esac

NAME="crush-$VERSION-$TARGET"
DEST="$ROOT/$VERSION"
BIN="$DEST/bin"

check_bin() {
    for tool in crush-run crush-pkg; do
        if [ ! -x "$BIN/$tool" ]; then
            return 1
        fi
    done
    return 0
}

if check_bin; then
    echo "setup-crush: crush $VERSION already installed in $BIN" >&2
    echo "$BIN"
    exit 0
fi

WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

fetch() { # url out
    curl --fail --silent --show-error --location --retry 3 --retry-delay 2 \
        --proto '=https' --tlsv1.2 -o "$2" "$1"
}

echo "setup-crush: downloading $NAME.tar.gz from $REPO v$VERSION" >&2
if ! fetch "$BASE/v$VERSION/$NAME.tar.gz" "$WORK/$NAME.tar.gz"; then
    echo "setup-crush: no release asset $NAME.tar.gz for v$VERSION in $REPO" >&2
    exit 1
fi
fetch "$BASE/v$VERSION/SHA256SUMS" "$WORK/SHA256SUMS"

(
    cd "$WORK"
    if ! grep -E "  $NAME\.tar\.gz\$" SHA256SUMS > want.sha256; then
        echo "setup-crush: SHA256SUMS of v$VERSION has no entry for $NAME.tar.gz" >&2
        exit 1
    fi
    if ! sha256sum --check --status want.sha256; then
        echo "setup-crush: checksum mismatch for $NAME.tar.gz (SHA256SUMS)" >&2
        exit 1
    fi
)

GOT="$(sha256sum "$WORK/$NAME.tar.gz" | cut -d' ' -f1)"
if [ -n "$PIN_SHA" ] && [ "$GOT" != "$PIN_SHA" ]; then
    echo "setup-crush: checksum mismatch for $NAME.tar.gz: pinned $PIN_SHA, got $GOT" >&2
    exit 1
fi

tar -xzf "$WORK/$NAME.tar.gz" -C "$WORK"
mkdir -p "$BIN"
for f in "$WORK/$NAME"/*; do
    case "$(basename "$f")" in
        LICENSE-*|README.md|BUILD-INFO) cp "$f" "$DEST/" ;;
        *) [ -f "$f" ] && [ -x "$f" ] && cp "$f" "$BIN/" ;;
    esac
done

if ! check_bin; then
    echo "setup-crush: $NAME.tar.gz did not contain crush-run and crush-pkg" >&2
    exit 1
fi
echo "setup-crush: installed crush $VERSION ($GOT) to $BIN" >&2
echo "$BIN"
