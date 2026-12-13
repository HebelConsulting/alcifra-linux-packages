# Rendered by scripts/publish.sh from packaging/tap/alcifra-desktop.rb.tpl — edit the template, never this file.
cask "alcifra-desktop" do
  version "@@VERSION@@"

  on_intel do
    sha256 "@@SHA_DMG_X64@@"
    url "https://github.com/HebelConsulting/Alcifra/releases/download/v#{version}/Alcifra-#{version}-x64.dmg"
  end

  on_arm do
    sha256 "@@SHA_DMG_ARM64@@"
    url "https://github.com/HebelConsulting/Alcifra/releases/download/v#{version}/Alcifra-#{version}-arm64.dmg"
  end

  name "Alcifra"
  desc "Desktop client for an Alcifra installation"
  homepage "https://alcifra.dev"

  app "Alcifra.app"
end
