# Draft for submission to Homebrew/homebrew-cask (Casks/a/apass.rb) — vendor-built binary, see alcifra-cli.rb.
cask "apass" do
  arch arm: "osx-arm64", intel: "osx-x64"

  version "@@VERSION@@"
  sha256 arm:   "@@SHA_APASS_OSX_ARM64@@",
         intel: "@@SHA_APASS_OSX_X64@@"

  url "https://github.com/HebelConsulting/Alcifra/releases/download/v#{version}/apass-tool-#{version}-#{arch}.tar.gz"
  name "apass"
  desc "Password-store CLI for an Alcifra installation"
  homepage "https://alcifra.dev/"

  livecheck do
    url :url
    strategy :github_latest
  end

  binary "apass"
end
