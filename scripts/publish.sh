#!/bin/bash
# Publishes the signed rpm/apt repositories and bumps the Homebrew tap (ADR 1166, AlcifraPrivate repo).
#
# Serves the CURRENT and the PREVIOUS release, rebuilt each run from their release assets — pruning is a
# property of the build, and a failed run heals on the next tick. The workflow supplies GPG_KEY_FINGERPRINT,
# TAP_PUSH_TOKEN, MIRROR, TAP_REPO and PAGES_URL, and imports the signing key before this script runs.
#
# REHEARSAL SEAMS, for running the whole thing against a local directory of assets (a rehearsal that skips a step
# proves nothing about it): ASSET_BASE overrides where release assets are read from — a file:// URL works — and an
# EMPTY TAP_PUSH_TOKEN skips the push (with a warning) instead of failing after the deploy.
#
# Tree written under public/:
#   rpm/el9/x86_64/*.rpm + repodata/ (repomd.xml.asc signs the metadata: repo_gpgcheck=1)
#   deb/pool/main/*.deb + dists/stable/ (Release, Release.gpg, InRelease)
#   keys/alcifra-packages.asc, alcifra.repo, alcifra.list, manifest.json
# A run that found nothing to do writes .publish-skip and exits 0; the workflow then deploys nothing. FORCE_PUBLISH=1
# deploys anyway — the skip compares RELEASES, and a change to the site's own templates (the landing page) is not a
# release yet still belongs on the site.
set -euo pipefail

: "${GPG_KEY_FINGERPRINT:?GPG_KEY_FINGERPRINT is not set}"
MIRROR="${MIRROR:-HebelConsulting/Alcifra}"
TAP_REPO="${TAP_REPO:-HebelConsulting/homebrew-alcifra}"
PAGES_URL="${PAGES_URL:-https://hebelconsulting.github.io/alcifra-linux-packages}"
ASSET_BASE="${ASSET_BASE:-https://github.com/$MIRROR/releases/download}"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
WORK="$ROOT/work"
PUBLIC="$ROOT/public"
rm -rf "$WORK" "$PUBLIC" "$ROOT/.publish-skip"
mkdir -p "$WORK" "$PUBLIC/rpm/el9/x86_64" "$PUBLIC/deb/pool/main" "$PUBLIC/keys"

say() { echo "==> $*"; }
die() { echo "::error::$*" >&2; exit 1; }

# ---------------------------------------------------------------- which releases
say "Reading the mirror's tags"
mapfile -t tags < <(git ls-remote --tags --refs "https://github.com/$MIRROR" 'v*' \
  | awk '{print $2}' | sed 's#refs/tags/##' | grep -E '^v[0-9]+(\.[0-9]+){2}$' | sort -V)
[ "${#tags[@]}" -ge 1 ] || die "no release tags found on $MIRROR"
current="${tags[-1]}"
previous=""
if [ "${#tags[@]}" -ge 2 ]; then previous="${tags[-2]}"; fi
say "current=$current previous=${previous:-none}"

# ---------------------------------------------------------------- what the site already serves
served_file="$WORK/manifest.served.json"
served_tags=""
if curl -fsSL --max-time 30 "$PAGES_URL/manifest.json" -o "$served_file" 2>/dev/null; then
  served_tags=$(jq -r '.versions[].tag' "$served_file" 2>/dev/null || true)
fi

tap_version() {
  curl -fsSL --max-time 30 "https://raw.githubusercontent.com/$TAP_REPO/main/Formula/alcifra-cli.rb" 2>/dev/null \
    | sed -n 's/^  version "\(.*\)"$/\1/p' | head -1 || true
}

wanted=("$current")
if [ -n "$previous" ]; then wanted+=("$previous"); fi

need_build=false
for tag in "${wanted[@]}"; do
  grep -qxF "$tag" <<< "$served_tags" || need_build=true
done

if [ "${FORCE_PUBLISH:-false}" != "true" ] && ! $need_build && [ "$(tap_version)" = "${current#v}" ]; then
  say "Nothing to publish: the site serves ${wanted[*]} and the tap is at ${current#v}"
  touch "$ROOT/.publish-skip"
  exit 0
fi

# ---------------------------------------------------------------- assets
fetch_asset() {  # $1 tag, $2 asset name — echoes the local path
  local tag="$1" asset="$2" dir="$WORK/assets/$1"
  mkdir -p "$dir"
  [ -f "$dir/$asset" ] \
    || curl -fsSL --retry 3 --max-time 300 "$ASSET_BASE/$tag/$asset" \
         -o "$dir/$asset" \
    || die "$tag has no asset $asset — backfill the release first (in the mirror): gh workflow run distribution-publish.yml --ref main -f tag=$tag"
  printf '%s\n' "$dir/$asset"
}

extract() { mkdir -p "$2" && tar -xzf "$1" -C "$2"; }
sha() { sha256sum "$1" | awk '{print $1}'; }

# ---------------------------------------------------------------- nfpm
say "Installing nfpm"
nfpm_version="v2.49.2"
nfpm_tar="nfpm_${nfpm_version#v}_Linux_x86_64.tar.gz"
(
  cd "$WORK"
  curl -fsSL --max-time 120 "https://github.com/goreleaser/nfpm/releases/download/$nfpm_version/$nfpm_tar" -o "$nfpm_tar"
  curl -fsSL --max-time 120 "https://github.com/goreleaser/nfpm/releases/download/$nfpm_version/checksums.txt" -o checksums.txt
  awk -v f="$nfpm_tar" '$2 == f {print $1"  "f}' checksums.txt | sha256sum -c - >/dev/null \
    || die "the nfpm download failed its checksum"
  tar -xzf "$nfpm_tar" nfpm
)
NFPM="$WORK/nfpm"

# ---------------------------------------------------------------- build
build_release() {  # $1 tag
  local tag="$1"
  local v="${tag#v}"
  local stage="$WORK/$v"
  say "Building packages for $tag"

  # Assign first: a command substitution's failure inside another command's arguments does NOT abort under
  # set -e (only an assignment's does), and the run would continue with an empty path.
  local desktop_tar alcifra_tar apass_tar
  desktop_tar="$(fetch_asset "$tag" "Alcifra-$v-linux-x64.tar.gz")"
  alcifra_tar="$(fetch_asset "$tag" "alcifra-tool-$v-linux-x64.tar.gz")"
  apass_tar="$(fetch_asset "$tag" "apass-tool-$v-linux-x64.tar.gz")"
  extract "$desktop_tar" "$stage/desktop"
  extract "$alcifra_tar" "$stage/alcifra"
  extract "$apass_tar" "$stage/apass"
  [ -x "$stage/alcifra/alcifra" ] || die "the alcifra tarball of $tag carries no alcifra binary"
  [ -x "$stage/apass/apass" ] || die "the apass tarball of $tag carries no apass binary"

  # The desktop tarball nests its payload under Alcifra-<version>-linux-x64/ (scripts/package-windows-linux.sh
  # stages a directory); find the binary rather than assume a layout.
  local desktop_bin desktop_root entry=""
  desktop_bin="$(find "$stage/desktop" -maxdepth 2 -type f -name Alcifra.DesktopClient -print -quit)"
  [ -n "$desktop_bin" ] && [ -x "$desktop_bin" ] || die "the desktop tarball of $tag carries no binary"
  desktop_root="$(dirname "$desktop_bin")"

  # The tarball's desktop entry carries a placeholder Exec (its install.sh rewrites it); the package's is the
  # /usr/bin wrapper below.
  for candidate in "$desktop_root"/share/applications/*.desktop; do
    [ -f "$candidate" ] || continue
    entry="$stage/alcifra.desktop"
    sed -e 's|^Exec=.*|Exec=alcifra-desktop|' -e '/^TryExec=/d' "$candidate" > "$entry"
    break
  done
  [ -n "$entry" ] || die "the desktop tarball of $tag carries no .desktop entry"

  # nfpm expands no environment variables in content paths (it treats ${VAR} as a literal glob), so the configs
  # are RENDERED first, exactly like the tap templates.
  local render="$WORK/nfpm-$v"
  mkdir -p "$render"
  for pkg in alcifra apass alcifra-desktop; do
    sed -e "s|@@VERSION@@|$v|g" \
        -e "s|@@ALCIFRA_BIN@@|$stage/alcifra/alcifra|g" \
        -e "s|@@APASS_BIN@@|$stage/apass/apass|g" \
        -e "s|@@DESKTOP_BIN@@|$desktop_bin|g" \
        -e "s|@@DESKTOP_ENTRY@@|$entry|g" \
        -e "s|@@ICON_DIR@@|$desktop_root/share/icons/hicolor|g" \
        -e "s|@@ROOT@@|$ROOT|g" \
        "$ROOT/packaging/nfpm/$pkg.yaml" > "$render/$pkg.yaml"
  done

  for spec in "alcifra:rpm:$PUBLIC/rpm/el9/x86_64" "alcifra:deb:$PUBLIC/deb/pool/main/a/alcifra" \
              "apass:rpm:$PUBLIC/rpm/el9/x86_64" "apass:deb:$PUBLIC/deb/pool/main/a/apass" \
              "alcifra-desktop:rpm:$PUBLIC/rpm/el9/x86_64" "alcifra-desktop:deb:$PUBLIC/deb/pool/main/a/alcifra-desktop"; do
    pkg="${spec%%:*}"; rest="${spec#*:}"; target="${rest%%:*}"; out="${rest#*:}"
    mkdir -p "$out"
    "$NFPM" package --config "$render/$pkg.yaml" --packager "$target" --target "$out"
  done
}

for tag in "${wanted[@]}"; do
  # A FORCED run rebuilds the packages even when the versions are already served: the force exists for template
  # changes, and deploying a site whose packages were not rebuilt would ship an empty repository.
  if $need_build || [ "${FORCE_PUBLISH:-false}" = "true" ]; then build_release "$tag"; fi
done

# ---------------------------------------------------------------- sign the rpm packages, then the metadata
say "Signing rpm packages"
export GPG_TTY=/dev/null
# rpm's built-in default is /usr/bin/gpg2, which Debian does not have (it ships gpg only) — name the binary
# that is actually on PATH.
GPG_BIN="$(command -v gpg)"
for rpm in "$PUBLIC"/rpm/el9/x86_64/*.rpm; do
  rpmsign --addsign \
    --define "__gpg $GPG_BIN" \
    --define "_gpg_name $GPG_KEY_FINGERPRINT" \
    --define "__gpg_sign_cmd %{__gpg} --batch --no-armor --pinentry-mode loopback --passphrase '' --no-secmem-warning -u %{_gpg_name} --detach-sign --output %{__signature_filename} %{__plaintext_filename}" \
    "$rpm" >/dev/null
done

say "Building the rpm metadata (signed)"
createrepo_c --quiet "$PUBLIC/rpm/el9/x86_64"
gpg --batch --yes --armor --detach-sign -u "$GPG_KEY_FINGERPRINT" "$PUBLIC/rpm/el9/x86_64/repodata/repomd.xml"

say "Building the apt metadata (signed)"
cd "$PUBLIC/deb"
mkdir -p dists/stable/main/binary-amd64
apt-ftparchive packages pool > dists/stable/main/binary-amd64/Packages
gzip -9nkf dists/stable/main/binary-amd64/Packages
apt-ftparchive \
  -o APT::FTPArchive::Release::Origin=Alcifra \
  -o APT::FTPArchive::Release::Label=Alcifra \
  -o APT::FTPArchive::Release::Suite=stable \
  -o APT::FTPArchive::Release::Codename=stable \
  -o APT::FTPArchive::Release::Components=main \
  -o APT::FTPArchive::Release::Architectures=amd64 \
  release dists/stable > dists/stable/Release
gpg --batch --yes -u "$GPG_KEY_FINGERPRINT" -o dists/stable/InRelease --clearsign dists/stable/Release
gpg --batch --yes -u "$GPG_KEY_FINGERPRINT" -o dists/stable/Release.gpg -abs dists/stable/Release
cd "$ROOT"

# ---------------------------------------------------------------- key, repo files, manifest
say "Writing keys and repository definitions"
gpg --batch --armor --export "$GPG_KEY_FINGERPRINT" > "$PUBLIC/keys/alcifra-packages.asc"
touch "$PUBLIC/.nojekyll"

cat > "$PUBLIC/alcifra.repo" <<REPO
[alcifra]
name=Alcifra packages
baseurl=$PAGES_URL/rpm/el9/\$basearch
enabled=1
gpgcheck=1
repo_gpgcheck=1
gpgkey=$PAGES_URL/keys/alcifra-packages.asc
REPO

cat > "$PUBLIC/alcifra.list" <<LIST
deb [signed-by=/etc/apt/keyrings/alcifra-packages.asc] $PAGES_URL/deb stable main
LIST

# The manifest keeps each already-served version's original publishedAt: a rebuild is not a new publication.
now="$(date -u +%Y-%m-%dT%H:%M:%SZ)"
{
  printf '{\n  "generatedAt": "%s",\n  "versions": [\n' "$now"
  first=1
  for tag in "${wanted[@]}"; do
    published="$now"
    if [ -f "$served_file" ]; then
      old=$(jq -r --arg t "$tag" '.versions[] | select(.tag == $t) | .publishedAt' "$served_file" 2>/dev/null | head -1)
      [ -n "$old" ] && published="$old"
    fi
    [ "$first" = 1 ] || printf ',\n'
    first=0
    printf '    { "tag": "%s", "version": "%s", "publishedAt": "%s" }' "$tag" "${tag#v}" "$published"
  done
  printf '\n  ]\n}\n'
} > "$PUBLIC/manifest.json"

# The site's front door. Everything under it already worked without one (Pages answers index.html at the root
# and 404s otherwise), but a repository URL a person may open should say what it is.
fingerprint_display=$(printf '%s' "$GPG_KEY_FINGERPRINT" | sed 's/\(....\)/\1 /g' | sed 's/ $//')
# The rows go in through sed's read-file form: a multi-line value in an s||| replacement is an unterminated
# command (first forced deploy).
rows_file="$WORK/version-rows.html"
: > "$rows_file"
while IFS=$'\t' read -r v published; do
  printf '  <tr><td>%s</td><td>%s</td></tr>\n' "$v" "$published" >> "$rows_file"
done < <(jq -r '.versions[] | [.version, .publishedAt] | @tsv' "$PUBLIC/manifest.json")
sed -e "s|@@BASE@@|$PAGES_URL|g" \
    -e "s|@@FINGERPRINT@@|$fingerprint_display|g" \
    -e "/@@VERSION_ROWS@@/r $rows_file" \
    -e "/@@VERSION_ROWS@@/d" \
    "$ROOT/packaging/index.html.tpl" > "$PUBLIC/index.html"

# ---------------------------------------------------------------- the tap
say "Bumping the tap"
render_tap() {  # $1 tag — downloads what the formulae name and writes them into the tap clone
  local tag="$1"
  local v="${tag#v}"
  local osx_arm osx_x64 linux_x64 dmg_arm dmg_x64
  osx_arm="$(sha "$(fetch_asset "$tag" "alcifra-tool-$v-osx-arm64.tar.gz")")"
  osx_x64="$(sha "$(fetch_asset "$tag" "alcifra-tool-$v-osx-x64.tar.gz")")"
  linux_x64="$(sha "$(fetch_asset "$tag" "alcifra-tool-$v-linux-x64.tar.gz")")"
  local a_osx_arm a_osx_x64 a_linux_x64
  a_osx_arm="$(sha "$(fetch_asset "$tag" "apass-tool-$v-osx-arm64.tar.gz")")"
  a_osx_x64="$(sha "$(fetch_asset "$tag" "apass-tool-$v-osx-x64.tar.gz")")"
  a_linux_x64="$(sha "$(fetch_asset "$tag" "apass-tool-$v-linux-x64.tar.gz")")"
  dmg_arm="$(sha "$(fetch_asset "$tag" "Alcifra-$v-arm64.dmg")")"
  dmg_x64="$(sha "$(fetch_asset "$tag" "Alcifra-$v-x64.dmg")")"

  sed -e "s/@@VERSION@@/$v/g" -e "s/@@SHA_OSX_ARM64@@/$osx_arm/g" -e "s/@@SHA_OSX_X64@@/$osx_x64/g" \
      -e "s/@@SHA_LINUX_X64@@/$linux_x64/g" \
      "$ROOT/packaging/tap/alcifra-cli.rb.tpl" > "$WORK/tap/Formula/alcifra-cli.rb"
  sed -e "s/@@VERSION@@/$v/g" -e "s/@@SHA_OSX_ARM64@@/$a_osx_arm/g" -e "s/@@SHA_OSX_X64@@/$a_osx_x64/g" \
      -e "s/@@SHA_LINUX_X64@@/$a_linux_x64/g" \
      "$ROOT/packaging/tap/apass.rb.tpl" > "$WORK/tap/Formula/apass.rb"
  sed -e "s/@@VERSION@@/$v/g" -e "s/@@SHA_DMG_ARM64@@/$dmg_arm/g" -e "s/@@SHA_DMG_X64@@/$dmg_x64/g" \
      "$ROOT/packaging/tap/alcifra-desktop.rb.tpl" > "$WORK/tap/Casks/alcifra-desktop.rb"
}

if [ -z "${TAP_PUSH_TOKEN:-}" ]; then
  mkdir -p "$WORK/tap/Formula" "$WORK/tap/Casks"
  render_tap "$current"
  say "::warning::TAP_PUSH_TOKEN is empty — the tap was rendered but NOT pushed (rehearsal)"
else
(
  mkdir -p "$WORK/tap"
  cd "$WORK/tap"
  git init -q -b main
  git remote add origin "https://x-access-token:$TAP_PUSH_TOKEN@github.com/$TAP_REPO.git"
  git fetch -q --depth 1 origin main
  # The tap's OWN tree lands FIRST, and the renders go over it. (A --mixed reset once staged the deletion of
  # everything we do not render — the tap silently lost its README; rendering before the reset would instead
  # revert a version bump's other files to the tap's previous contents.)
  git reset -q --hard FETCH_HEAD
  mkdir -p Formula Casks
  render_tap "$current"
  # The console tool's formula was named `alcifra` until 0.72.0; it is `alcifra-cli` now (the desktop cask keeps
  # the product name in its own token). Remove the retired file rather than leaving a frozen copy behind.
  rm -f Formula/alcifra.rb
  if [ -z "$(git status --porcelain)" ]; then
    say "The tap already names ${current#v}"
  else
    git add -A
    git -c user.name="Florian Hebel" -c user.email="fhebel@users.noreply.github.com" \
        commit -q -m "alcifra ${current#v}"
    git push -q origin HEAD:main
    say "The tap now names ${current#v}"
  fi
)
fi

say "Published ${wanted[*]}"
