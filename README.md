# alcifra-linux-packages — the signed rpm and apt repositories

The packaging repository for **Alcifra**: it builds the `.rpm` and `.deb` packages of the console tools
(`alcifra`, `apass`) and the desktop client (`alcifra-desktop`) from the public releases, signs them, and serves
them as ordinary dnf and apt repositories from **GitHub Pages**:

<https://hebelconsulting.github.io/alcifra-linux-packages/>

## Install

Rocky Linux 9+ / RHEL 9+:

```sh
sudo curl -fsSL https://hebelconsulting.github.io/alcifra-linux-packages/alcifra.repo -o /etc/yum.repos.d/alcifra.repo
sudo dnf install alcifra apass alcifra-desktop
```

Debian 12+ / Ubuntu 22.04+:

```sh
sudo install -d -m 0755 /etc/apt/keyrings
curl -fsSL https://hebelconsulting.github.io/alcifra-linux-packages/keys/alcifra-packages.asc \
  | sudo tee /etc/apt/keyrings/alcifra-packages.asc >/dev/null
curl -fsSL https://hebelconsulting.github.io/alcifra-linux-packages/alcifra.list \
  | sudo tee /etc/apt/sources.list.d/alcifra.list >/dev/null
sudo apt update && sudo apt install alcifra apass alcifra-desktop
```

macOS and Linuxbrew users install through the tap instead: `brew tap HebelConsulting/alcifra`.

Everything is signed with one key — the signal is in `keys/alcifra-packages.asc`, fingerprint
`FCF8130A 205079DE 5A42B95B D7DC20D8 54236C3A`.

## How it publishes

`scripts/publish.sh` (run by `.github/workflows/publish.yml` on a schedule and by hand) reads the public
mirror's release tags, serves the **current and previous** release, and does nothing when both are already
served and the Homebrew tap names the current one. Every run rebuilds from the release assets, so a failed run
heals on the next tick, and pruning is a property of the build rather than a cleanup step. The tap's formulae
and cask are rendered from `packaging/tap/*.tpl` and pushed to `HebelConsulting/homebrew-alcifra`.

The design is ADR 1166 in the AlcifraPrivate repository; the operator's page (inputs, failure modes, backup,
rotation) is its `docs/deploy/packages.md`.

## License

Apache 2.0 — see LICENSE.
