# Rendered by scripts/publish.sh from packaging/tap/alcifra.rb.tpl — edit the template, never this file.
class Alcifra < Formula
  desc "Administrative CLI for an Alcifra installation"
  homepage "https://alcifra.dev"
  version "@@VERSION@@"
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

  on_linux do
    url "https://github.com/HebelConsulting/Alcifra/releases/download/v@@VERSION@@/alcifra-tool-@@VERSION@@-linux-x64.tar.gz"
    sha256 "@@SHA_LINUX_X64@@"
  end

  def install
    bin.install "alcifra"
  end

  test do
    system "#{bin}/alcifra", "--help"
  end
end
