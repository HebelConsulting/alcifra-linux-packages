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
engineer — an OSS project with a real user base is the bar. Until accepted, the tap (`HebelConsulting/homebrew-alcifra`) remains the install path, with its one-time `brew trust`.
