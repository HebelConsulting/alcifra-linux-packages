# Draft for submission to Homebrew/homebrew-cask (Casks/a/alcifra-cli.rb) — the console tool ships as a vendor-built
# binary, which is what casks distribute (homebrew-core builds from source). Render with render-casks.sh; audit
# with: brew audit --cask --new ./alcifra-cli.rb
cask "alcifra-cli" do
  arch arm: "osx-arm64", intel: "osx-x64"

  version "@@VERSION@@"
  sha256 arm:   "@@SHA_CLI_OSX_ARM64@@",
         intel: "@@SHA_CLI_OSX_X64@@"

  url "https://github.com/HebelConsulting/Alcifra/releases/download/v#{version}/alcifra-tool-#{version}-#{arch}.tar.gz"
  name "alcifra"
  desc "Administrative CLI for an Alcifra installation"
  homepage "https://alcifra.dev/"

  livecheck do
    url :url
    strategy :github_latest
  end

  binary "alcifra"
end
