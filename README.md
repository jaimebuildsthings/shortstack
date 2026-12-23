# shortstack

<img src="assets/icon.png" width="128" alt="The shortstack icon: three cascaded windows">

Keyboard shortcuts and window management for macOS, in about 600 lines of Swift that
you build yourself.

- Open an app, or switch to it, with one key combination.
- Cascade the windows of each display, as large as the display allows.
- Bring the first, second, third window of the cascade to the front.
- Make the window in use fill its display, and put it back.
- Move the window in use to the display on the left or the right.
- Give any menu item a key, such as Window > Zoom.

There is nothing to download but this source. The install script compiles it on your Mac
with Apple's own tools, so what runs is what you can read in `src/`.

Tested on macOS 27.3 only.

## Install

You need the Command Line Tools (`xcode-select --install`).

With Homebrew:

```sh
brew tap jaimebuildsthings/shortstack
brew trust jaimebuildsthings/shortstack
brew install shortstack
shortstack apply
```

`brew trust` is needed because Homebrew only loads formulas from its own taps unless you
say that you trust the tap. Older versions of Homebrew do not have the command: leave
that line out there.

Homebrew only fetches the source and adds the `shortstack` command. `shortstack apply`
builds the apps on your Mac, starts them and applies your shortcuts. Run it again after
`brew upgrade`. For the code on `main` instead of the last release, use
`brew install --HEAD shortstack`.

Or from a clone, where `./install` does the same as `shortstack apply`, and `./uninstall`
the same as `shortstack remove`:

```sh
git clone https://github.com/jaimebuildsthings/shortstack.git
cd shortstack
./install
```

The first run creates `~/.config/shortstack/shortcuts` from `shortcuts.example`. Edit it
and run `shortstack apply` again. Run it after every change of that file.

macOS will tell you that "Shortstack Daemon" can run in the background. That is the
app that listens for your keys.

## Shortcuts

One per line, as `keys | action`:

```
^~s | com.apple.Safari
^~c | cascade
^~1 | window 1
^~return | fill
^~left | display left
^~right | display right
^~m | menu Zoom
```

Keys are `^` control, `~` option, `@` command and `$` shift, followed by a letter, a
digit, `return`, `space`, `left`, `right`, `up` or `down`.

| Action                 | What it does                                                                   |
| ---------------------- | ------------------------------------------------------------------------------ |
| `com.apple.Safari`     | Opens the app with this bundle identifier, or switches to it                   |
| `~/Applications/X.app` | The same, for an app by its path                                               |
| `cascade`              | Cascades the windows of each display                                           |
| `window 2`             | Brings the second window of this display's cascade to the front                |
| `fill`                 | Makes the window in use fill its display, or puts it back                      |
| `display left`         | Moves the window in use to the display on the left. Also `right`, `up`, `down` |
| `next display`         | Moves it to the next display, whichever side that is on                        |
| `menu Zoom`            | Gives this menu item the keys, in every app that has it                        |

To find a bundle identifier, run `osascript -e 'id of app "Safari"'`.

Each display has its own cascade. `window 2` means the second window on the display
you are working on: the one of the window that has the focus. Windows are counted from
the one at the top left, and a window that you have moved since is no longer part of
the cascade.

`fill` on a window that it has filled puts the window back where it was, unless you
have moved or resized it since.

An app that is open picks up a new menu key the next time it starts. A menu key that
you delete from the file stays set: remove it in System Settings > Keyboard > Keyboard
Shortcuts > App Shortcuts.

## Permission

shortstack is two apps, so that the permission goes to as little code as possible:

- **Shortstack Daemon** runs in the background and listens for your keys. It needs no
  permission. macOS only tells it about the keys it has registered.
- **Shortstack** runs for a moment when you cascade, fill or move a window, then quits. Moving the
  windows of other apps needs the permission that macOS calls Accessibility, and from
  macOS 27.3 on System & App Protection Override.

The first time you cascade, an alert offers to open System Settings. Add Shortstack
with the + button, on the page Privacy & Security > System & App Protection Override.

macOS 27.3 gives you two choices:

- **Control of the whole Mac.** One approval, and macOS makes you confirm a list of
  everything such an app could do. Shortstack does none of it, but macOS cannot
  give less than all of it.
- **Chosen apps only.** Safer, and it works, but every app has to be added and approved
  on its own. Apps that are not on the list are left out of the cascade.

Things to know:

- The approval belongs to the exact build. If you update shortstack and `src/windows`
  has changed, macOS asks again: remove the old entry with the - button and add the app
  again. The install script does not rebuild an app whose source is unchanged.
- For the same reason, a program that replaces the app on disk does not get its
  permission.
- Both apps are built with the hardened runtime, so that other programs cannot load
  their code into them.
- Neither app uses the network. Shortstack reads the position, size and state of
  windows, and never their titles or contents. The only things it writes are its log
  and where the filled windows were, in `~/Library/Caches/shortstack`.

## Logs

- `~/Library/Logs/Shortstack Daemon.log`: keys that could not be registered, apps that
  were not found.
- `~/Library/Logs/Shortstack.log`: what the last cascade did with each app.

## Limits

- Letters and digits are found by their position on a US keyboard.
- Windows that are minimized or full screen, and dialogs, are left as they are.
- A key that another app has registered first cannot be taken. The log says so.

## Uninstall

```sh
shortstack remove
brew uninstall shortstack
```

In that order: the first removes the apps and their permissions, the second the command.
It keeps `~/.config/shortstack`. Keys of menu items stay until you remove them in System
Settings > Keyboard > Keyboard Shortcuts > App Shortcuts.

## Tests

```sh
swift test             # reading the shortcuts, and where windows go
tests/install          # the menu items of the shortcuts file
.github/scripts/test   # the release and lint scripts
```

A workflow runs them on each pull request. What talks to macOS, such as moving a window
or registering a key, has no tests: try it with `./install`.

## Releases

Commits and pull request titles follow [Conventional Commits](https://www.conventionalcommits.org),
and a check on each pull request enforces it. After a merge to `main`, a workflow reads
the commits since the last release: `fix` and `perf` raise the patch number, `feat` the
minor one, and a breaking change (`!` before the colon) the major one, or the minor one
before 1.0. If any of them is there, it tags the release and updates the formula in
[homebrew-shortstack](https://github.com/jaimebuildsthings/homebrew-shortstack). The
formula is written from `.github/formula/shortstack.rb`. The last release is the one
that the formula in the tap installs: a tag alone does not make a release.

## License

MIT. See `LICENSE`.
