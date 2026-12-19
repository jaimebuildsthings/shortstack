# This file is written by the release workflow of jaimebuildsthings/shortstack
# from .github/formula/shortstack.rb there. Change it there, not in the tap.
#
# Installs the source of shortstack and its command. The apps are built by
# "shortstack apply", on the Mac of the user and outside of Homebrew: a formula
# may not write to ~/Applications, start a login item or set keyboard shortcuts.
class Shortstack < Formula
  desc "Keyboard shortcuts and window management, built from source on your Mac"
  homepage "https://github.com/jaimebuildsthings/shortstack"
  url "https://github.com/jaimebuildsthings/shortstack.git",
      tag:      "{{tag}}",
      revision: "{{revision}}"
  license "MIT"
  head "https://github.com/jaimebuildsthings/shortstack.git", branch: "main"

  depends_on :macos

  def install
    libexec.install "assets", "bin", "install", "uninstall", "shortcuts.example", "src"
    bin.install_symlink libexec/"bin/shortstack"
  end

  def caveats
    <<~EOS
      To build the apps and start them, run:
        shortstack apply
      Run it again after you change ~/.config/shortstack/shortcuts, and after an
      upgrade. If an upgrade changed the app that moves windows, macOS asks for
      its permission again.

      Before "brew uninstall shortstack", run:
        shortstack remove
    EOS
  end

  test do
    assert_match "usage: shortstack", shell_output("#{bin}/shortstack help")
  end
end
