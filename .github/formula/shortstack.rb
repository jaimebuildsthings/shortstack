# This file is written by the release job of jaimebuildsthings/shortstack from
# .github/formula/shortstack.rb there. Change it there, not in the tap.
# release: {{tag}} {{revision}}
#
# Installs shortstack and its command. "shortstack apply" then puts the apps in
# ~/Applications, outside of Homebrew: a formula may not write there, start a
# login item or set keyboard shortcuts.
class Shortstack < Formula
  desc "Keyboard shortcuts, mouse buttons and window management"
  homepage "https://github.com/jaimebuildsthings/shortstack"
  license "MIT"

  # Apple silicon gets the apps built from the tagged commit, which the release
  # job attaches to the release before it writes this file. Intel gets that
  # commit, and "shortstack apply" builds the apps. The url goes in a stable
  # block: brew style allows no url in a top-level on_arm.
  stable do
    on_arm do
      url "https://github.com/jaimebuildsthings/shortstack/releases/download/{{tag}}/shortstack-{{version}}-aarch64-apple-darwin.tar.gz"
      sha256 "{{sha256}}"
    end
    on_intel do
      url "https://github.com/jaimebuildsthings/shortstack.git",
          tag:      "{{tag}}",
          revision: "{{revision}}"
    end
  end

  head "https://github.com/jaimebuildsthings/shortstack.git", branch: "main"

  depends_on macos: :sonoma

  def install
    libexec.install "assets", "bin", "install", "uninstall", "shortcuts.example", "src"
    # Only in the build for Apple silicon. Without it, "shortstack apply" builds them.
    libexec.install "apps" if File.directory?("apps")
    bin.install_symlink libexec/"bin/shortstack"
  end

  def caveats
    <<~EOS
      To install the apps and start them, run:
        shortstack apply
      Run it again after you change ~/.config/shortstack/shortcuts, and after an
      upgrade. If an upgrade changed either app, macOS asks for the permission of
      Shortstack again.

      Before "brew uninstall shortstack", run:
        shortstack remove
    EOS
  end

  test do
    assert_match "usage: shortstack", shell_output("#{bin}/shortstack help")
    if build.stable? && Hardware::CPU.arm?
      daemon = libexec/"apps/Shortstack Daemon.app/Contents/MacOS/Shortstack Daemon"
      system daemon, "--check", libexec/"shortcuts.example"
      system "codesign", "--verify", libexec/"apps/Shortstack.app"
    end
  end
end
