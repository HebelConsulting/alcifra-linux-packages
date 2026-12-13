#!/bin/bash
# Renders the homebrew-cask submission drafts for one release into packaging/homebrew-cask/out/ — concrete files to
# copy into a homebrew-cask fork and open as PRs (one per cask), then audit:
#   brew audit --cask --new packaging/homebrew-cask/out/*.rb
#   brew style packaging/homebrew-cask/out/
# Usage: scripts/render-casks.sh [tag]   (default: the newest release tag of the mirror)
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
MIRROR="${MIRROR:-HebelConsulting/Alcifra}"
tag="${1:-$(git ls-remote --tags --refs "https://github.com/$MIRROR" 'v*' | awk '{print $2}' | sed 's#refs/tags/##' | grep -E '^v[0-9]+(\.[0-9]+){2}$' | sort -V | tail -1)}"
v="${tag#v}"
out="$ROOT/packaging/homebrew-cask/out"
tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
mkdir -p "$out"

sha() {  # $1 asset name
  local f="$tmp/$1"
  curl -fsSL --retry 3 "https://github.com/$MIRROR/releases/download/$tag/$1" -o "$f"
  if command -v sha256sum >/dev/null; then sha256sum "$f" | awk '{print $1}'; else shasum -a 256 "$f" | awk '{print $1}'; fi
}

render() {  # $1 template
  sed -e "s/@@VERSION@@/$v/g" \
      -e "s/@@SHA_DMG_ARM64@@/$(sha "Alcifra-$v-arm64.dmg")/g" \
      -e "s/@@SHA_DMG_X64@@/$(sha "Alcifra-$v-x64.dmg")/g" \
      -e "s/@@SHA_CLI_OSX_ARM64@@/$(sha "alcifra-tool-$v-osx-arm64.tar.gz")/g" \
      -e "s/@@SHA_CLI_OSX_X64@@/$(sha "alcifra-tool-$v-osx-x64.tar.gz")/g" \
      -e "s/@@SHA_APASS_OSX_ARM64@@/$(sha "apass-tool-$v-osx-arm64.tar.gz")/g" \
      -e "s/@@SHA_APASS_OSX_X64@@/$(sha "apass-tool-$v-osx-x64.tar.gz")/g" \
      "$1" > "$out/$(basename "$1" .tpl)"
}

for t in "$ROOT"/packaging/homebrew-cask/*.rb.tpl; do render "$t"; done
echo "Rendered $tag into $out:"
ls -1 "$out"
