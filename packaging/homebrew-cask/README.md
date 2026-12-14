# Submission drafts for Homebrew/homebrew-cask

Casks in the official taps need no `brew tap` and no `brew trust`; this directory holds the drafts that get us
there. **All three are casks, not core formulae**, and deliberately so: Homebrew core builds from source, while
casks distribute exactly what we ship — a notarized `.dmg` for the desktop, vendor-built binaries (`binary`
stanza) for the two console tools.

## Rendering and auditing

```sh
scripts/render-casks.sh [tag]          # default: the newest release tag; concrete files land in out/
brew audit --cask --new packaging/homebrew-cask/out/*.rb
brew style packaging/homebrew-cask/out/
```

Each draft carries a `livecheck` block against the GitHub release, so the cask repo's autobump can follow our
tags; if it does not, one `brew bump-cask-pr <token> --version X.Y.Z` per release keeps it current.

## Submitting

One PR per cask to <https://github.com/Homebrew/homebrew-cask> (their policy: separate PRs), each adding
`Casks/a/<token>.rb` with the rendered file. Review is theirs, and **notability** is the judgement we cannot
engineer — an OSS project with a real user base is the bar.

**Audited 2026-12-14 (brew audit --cask --new, staged in a local tap):** every draft passes its content checks
except two findings, and the submission is HELD by owner decision until both are gone:

1. **Notability** — the cask repo requires ≥75 stars, ≥30 forks and ≥30 watchers; the repository has 2★ / 0 / 0.
   Nothing on our side moves this; only the project's visibility does.
2. **Executable signature** (the two CLI casks) — a cask executable must satisfy a code requirement, and the
   tool binaries were unsigned bare Mach-O. Fixed in the core repository's `distribution-publish` workflow
   (Developer ID + notarization on a macOS runner); the rendered shas must therefore come from a release built
   AFTER that change.

Submission naming: the desktop cask is submitted as **`alcifra`** (the token `alcifra-desktop` is refused —
"cask token mentions desktop"); the tap keeps `alcifra-desktop` for its own cask, and `alcifra-cli`/`apass`
submit under their own names. Until accepted, the tap (`HebelConsulting/homebrew-alcifra`) remains the install
path, with its one-time `brew trust`.
