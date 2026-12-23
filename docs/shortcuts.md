# Shortcuts

The file `~/.config/shortstack/shortcuts` holds one shortcut per line, as `keys | action`.
`shortstack apply` creates it from [`shortcuts.example`](../shortcuts.example) if it is
not there, so your file may already use some of the keys below. Run that command again
after each change.

```text
# Lines that start with # are comments
^~s | com.apple.Safari
^~1 | window 1
^~left | display left
^~m | menu Zoom
```

## Keys

Write one or more modifiers in any order, then one key, without spaces.

| Modifier | Key     |
| -------- | ------- |
| `^`      | Control |
| `~`      | Option  |
| `@`      | Command |
| `$`      | Shift   |

The key is a letter, a digit, `return`, `space`, `tab`, `escape`, `[`, `]`, `left`, `right`,
`up` or `down`.

- Shift alone is not enough: add Control, Option or Command.
- Each combination can have one action.
- Letters, digits and brackets are found by their position on a US keyboard.
- A combination that another app registered first does not work. The log says so.

## Mouse buttons

Instead of a key, write `mouse` and the number of the button. Modifiers are optional:

```text
mouse3 | back
mouse4 | forward
mouse5 | mission control
^mouse3 | cascade
```

| Button   | On most mice                            |
| -------- | --------------------------------------- |
| `mouse2` | The wheel                               |
| `mouse3` | The side button for back                |
| `mouse4` | The side button for forward             |
| `mouse5` | The thumb button, on an MX Master 3S    |

These numbers were tested with an MX Master 3S over Bluetooth, without Logitech software.
If a button of your mouse does nothing, try the next number, up to `mouse31`.

The left and the right button cannot have an action.

The app under the pointer gets the click too. `mouse2 | cascade`, for example, also opens
a link in a browser if the pointer is on one.

### One app only

To give a button another action in one app, add `| in` and the bundle identifier of the
app. The app is the one under the pointer. A line for one app goes before a line for all:

```text
mouse3 | back
mouse3 | cascade | in com.apple.finder
mouse5 | mission control
mouse5 | nothing | in com.figma.Desktop
```

Shortstack cannot keep the click from the app. In an app that goes back by itself, such as
Chrome, `mouse3 | cascade | in com.google.Chrome` cascades the windows and also goes back.

Keys on the keyboard work the same in every app.

## Actions

| Action                 | What it does                                                    |
| ---------------------- | --------------------------------------------------------------- |
| `com.apple.Safari`     | Opens the app with this bundle identifier, or switches to it    |
| `~/Applications/X.app` | Opens the app at this path, or switches to it                   |
| `cascade`              | Cascades the windows of each display                            |
| `window 2`             | Brings the second window of the cascade to the front            |
| `fill`                 | Makes the window in use fill its display, or puts it back       |
| `display left`         | Moves the window in use to the display on the left              |
| `display right`        | Moves it to the display on the right                            |
| `display up`           | Moves it to the display above                                   |
| `display down`         | Moves it to the display below                                   |
| `next display`         | Moves it to the next display, whichever side that is on         |
| `back`                 | Goes back in the app under the pointer. Only for `mouse3`       |
| `forward`              | Goes forward in it. Only for `mouse4`                           |
| `mission control`      | Opens Mission Control                                           |
| `press @$[`            | Presses these keys in the app in use                            |
| `nothing`              | Does nothing, in an app where the button would do something     |
| `menu Zoom`            | Gives this menu item the keys, in every app that has it         |

To find a bundle identifier, ask for it by the name of the app:

```sh
osascript -e 'id of app "Safari"'
```

### Cascade

Each display has its own cascade. Windows that are minimized or full screen, and dialogs,
stay as they are.

`window 2` means the second window on the display in use, which is the one with the window
that has the focus. Windows are counted from the one at the top left. A window that you
moved after the cascade is no longer part of it.

### Fill

`fill` on a window that it filled before puts the window back where it was, unless you
moved or resized it since.

### Back and forward

Many apps, such as Chrome, go back and forward by themselves on the side buttons.
Shortstack leaves those alone, and sends a swipe to the apps that need one: those from
Apple, Firefox, Opera and ForkLift. This needs the [permission](permission.md).

### Press other keys

`press` turns a mouse button or a shortcut into other keys, written as in [Keys](#keys).
This needs the [permission](permission.md). For example, these lines make the side buttons
switch tabs in the terminal Rex:

```text
mouse3 | press @$[ | in com.superlogical.rex
mouse4 | press @$] | in com.superlogical.rex
```

Other terminals and browsers that switch tabs with Command-Shift-[ and Command-Shift-] work
the same way, with their own bundle identifier.

The keys go to the app in use. A mouse button does nothing if the pointer is over another
app or over the desktop. `press` cannot press the keys of another shortcut in the file.

### Menu items

The key of a menu item can be a letter, a digit, `return` or `space`. The arrow keys,
`tab`, `escape` and mouse buttons do not work here.

An app that is open picks up the keys the next time it starts.

A line that you delete from the file does not remove the keys. Remove them in **System
Settings > Keyboard > Keyboard Shortcuts > App Shortcuts**.

## Logs

- `~/Library/Logs/Shortstack Daemon.log`: mistakes in the file, keys that could not be
  registered, and apps that were not found or did not open.
- `~/Library/Logs/Shortstack.log`: what the last action of Shortstack did: moving a window, going
  back or forward, or pressing keys.
