# Rendered by scripts/publish.sh from packaging/tap/alcifra-cli.rb.tpl — edit the template, never this file.
class AlcifraCli < Formula
  desc "Administrative CLI for an Alcifra installation"
  homepage "https://alcifra.dev"
  # The package-manager-neutral default (everything that is not macOS runs this archive); the on_macos blocks
  # below override it there. Homebrew's formula audit allows no url inside on_linux, and a top-level url AFTER
  # on_macos would override it again on a Mac — the order is load-bearing, not style.
  url "https://github.com/HebelConsulting/Alcifra/releases/download/v@@VERSION@@/alcifra-tool-@@VERSION@@-linux-x64.tar.gz"
  version "@@VERSION@@"
  sha256 "@@SHA_LINUX_X64@@"
  license "Apache-2.0"

  on_macos do
    if Hardware::CPU.arm?
      url "https://github.com/HebelConsulting/Alcifra/releases/download/v@@VERSION@@/alcifra-tool-@@VERSION@@-osx-arm64.tar.gz"
      sha256 "@@SHA_OSX_ARM64@@"
    else
      url "https://github.com/HebelConsulting/Alcifra/releases/download/v@@VERSION@@/alcifra-tool-@@VERSION@@-osx-x64.tar.gz"
      sha256 "@@SHA_OSX_X64@@"
    end
  end

  def install
    bin.install "alcifra"
  end

  test do
    system "#{bin}/alcifra", "--help"
  end
end
