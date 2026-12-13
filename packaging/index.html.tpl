<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>Alcifra packages</title>
<style>
  :root { color-scheme: light dark; }
  body { font: 16px/1.6 system-ui, sans-serif; max-width: 52rem; margin: 3rem auto; padding: 0 1rem; }
  h1 { font-size: 1.6rem; } h2 { font-size: 1.15rem; margin-top: 2rem; }
  pre { background: #8882; padding: .8rem 1rem; overflow-x: auto; border-radius: 6px; }
  code { font-family: ui-monospace, monospace; }
  .muted { color: #888; font-size: .9rem; }
  table { border-collapse: collapse; } td, th { text-align: left; padding: .2rem .8rem .2rem 0; }
</style>
</head>
<body>
<h1>Alcifra packages</h1>
<p>Signed <code>.rpm</code> and <code>.deb</code> packages for <strong>Alcifra</strong>: the console tools
<code>alcifra</code> and <code>apass</code>, and the desktop client <code>alcifra-desktop</code>.
macOS and Linuxbrew users install through the Homebrew tap instead.</p>

<h2>Served versions</h2>
<table>
  <tr><th>Version</th><th>Published</th></tr>
@@VERSION_ROWS@@
</table>
<p class="muted">The repositories keep the current and the previous release.</p>

<h2>Rocky Linux 9+ / RHEL 9+</h2>
<pre><code>sudo curl -fsSL @@BASE@@/alcifra.repo -o /etc/yum.repos.d/alcifra.repo
sudo dnf install alcifra apass alcifra-desktop</code></pre>

<h2>Debian 12+ / Ubuntu 22.04+</h2>
<pre><code>sudo install -d -m 0755 /etc/apt/keyrings
curl -fsSL @@BASE@@/keys/alcifra-packages.asc | sudo tee /etc/apt/keyrings/alcifra-packages.asc &gt;/dev/null
curl -fsSL @@BASE@@/alcifra.list | sudo tee /etc/apt/sources.list.d/alcifra.list &gt;/dev/null
sudo apt update &amp;&amp; sudo apt install alcifra apass alcifra-desktop</code></pre>

<h2>macOS (Homebrew)</h2>
<pre><code>brew tap HebelConsulting/alcifra
brew trust HebelConsulting/alcifra   # once per tap: Homebrew refuses a third-party tap until trusted
brew install alcifra-cli apass
brew install --cask alcifra-desktop</code></pre>

<h2>Signing</h2>
<p>Every <code>.rpm</code> and both repositories' metadata are signed with one key; its public half is
<a href="keys/alcifra-packages.asc">keys/alcifra-packages.asc</a>.<br>
Fingerprint: <code>@@FINGERPRINT@@</code></p>

<h2>Files</h2>
<p class="muted">
<a href="manifest.json">manifest.json</a> ·
<a href="alcifra.repo">alcifra.repo</a> ·
<a href="alcifra.list">alcifra.list</a> ·
<a href="keys/alcifra-packages.asc">signing key</a> ·
<a href="rpm/el9/x86_64/">rpm/el9/x86_64/</a> ·
<a href="deb/">deb/</a>
</p>
</body>
</html>
