# shortstack

<img src="assets/icon.png" width="128" alt="The shortstack icon: three cascaded windows">

Keyboard shortcuts and window management for macOS, for people who want to read the code
that controls their windows. It is about 1,000 lines of Swift.

With one key combination or mouse button, you can:

- Open an app, or switch to it.
- Cascade the windows of each display, as large as the display allows.
- Bring the first, second or third window of the cascade to the front.
- Make the window in use fill its display, and put it back.
- Move the window in use to another display.
- Go back and forward with the side buttons of a mouse, in Safari and Finder too.
- Give a mouse button other keys in one app, such as those that switch tabs.
- Choose a menu item, such as **Window > Zoom**.

You can [build it yourself](#build-it-yourself) with Apple's own tools, so that what runs is
what you read in `src/`. Homebrew installs a build of the same source on Apple silicon.

Tested on macOS 27.3 only.

## Install

1. Install the `shortstack` command with [Homebrew](https://brew.sh). If your version of
   Homebrew has no `brew trust` command, leave that line out:

   ```sh
   brew tap jaimebuildsthings/shortstack
   brew trust jaimebuildsthings/shortstack
   brew install shortstack
   ```

2. Install the apps, start them and apply the example shortcuts:

   ```sh
   shortstack apply
   ```

   macOS tells you that "Shortstack Daemon" can run in the background. That is the app
   that listens for your keys.

3. Press Control-Option-S. Safari opens.

4. Press Control-Option-C to cascade your windows. The first time, an alert asks you to
   [give Shortstack permission](docs/permission.md#give-the-permission).

On Apple silicon, `shortstack apply` installs apps that GitHub built from the tagged source.
On Intel it builds them on your Mac, which needs the Command Line Tools.

### Build it yourself

To run only what you built, use a clone. This needs Apple's Command Line Tools. `./install`
does the same as `shortstack apply`, and `./uninstall` the same as `shortstack remove`:

```sh
xcode-select --install
git clone https://github.com/jaimebuildsthings/shortstack.git
cd shortstack
./install
```

## Change your shortcuts

1. Edit `~/.config/shortstack/shortcuts`. Each line is `keys | action`:

   ```text
   ^~s | com.apple.Safari
   ^~c | cascade
   ^~return | fill
   ```

2. Apply the file:

   ```sh
   shortstack apply
   ```

   If a line has a mistake, the command shows it and stops.

### Use the buttons of your mouse

The side buttons and the thumb button of a mouse such as the Logitech MX Master 3S work
without the software of its maker. Add these lines to the same file:

```text
mouse3 | back
mouse4 | forward
mouse5 | mission control
```

A button can also do [something else in one app](docs/shortcuts.md#one-app-only).

[Shortcuts](docs/shortcuts.md) lists every key, mouse button and action.

## Update

```sh
brew upgrade shortstack
shortstack apply
```

If the update changed the app that moves windows, macOS
[asks for its permission again](docs/permission.md#renew-the-permission-after-an-update).

## Uninstall

Remove the apps before the command that removes them:

```sh
shortstack remove
brew uninstall shortstack
```

`shortstack remove` deletes the apps, their permissions, their logs and their cache. Two
things stay:

- Your shortcuts, in `~/.config/shortstack`. Delete the folder if you do not want them.
- The keys of menu items. [Remove them in System Settings](docs/shortcuts.md#menu-items).

## Learn more

- [Shortcuts](docs/shortcuts.md): the keys, the actions, their limits and the logs.
- [Permission](docs/permission.md): what Shortstack may do, why, and how to allow it.
- [Contributing](CONTRIBUTING.md): the tests, the commit format and the releases.

To report a problem, [open an issue](https://github.com/jaimebuildsthings/shortstack/issues).

## License

MIT. See [LICENSE](LICENSE).
