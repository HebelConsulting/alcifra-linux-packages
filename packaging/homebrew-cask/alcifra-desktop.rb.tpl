# Draft for submission to Homebrew/homebrew-cask (Casks/a/alcifra-desktop.rb). Render with render-casks.sh;
# audit with: brew audit --cask --new ./alcifra-desktop.rb
cask "alcifra-desktop" do
  arch arm: "arm64", intel: "x64"

  version "@@VERSION@@"
  sha256 arm:   "@@SHA_DMG_ARM64@@",
         intel: "@@SHA_DMG_X64@@"

  url "https://github.com/HebelConsulting/Alcifra/releases/download/v#{version}/Alcifra-#{version}-#{arch}.dmg"
  name "Alcifra"
  desc "Desktop client for an Alcifra installation"
  homepage "https://alcifra.dev/"

  livecheck do
    url :url
    strategy :github_latest
  end

  depends_on macos: ">= :sonoma"

  app "Alcifra.app"
end
