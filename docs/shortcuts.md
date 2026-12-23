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

The key is a letter, a digit, `return`, `space`, `left`, `right`, `up` or `down`.

- Shift alone is not enough: add Control, Option or Command.
- Each combination can have one action.
- Letters and digits are found by their position on a US keyboard.
- A combination that another app registered first does not work. The log says so.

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

### Menu items

The key of a menu item can be a letter, a digit, `return` or `space`. The arrow keys do
not work here.

An app that is open picks up the keys the next time it starts.

A line that you delete from the file does not remove the keys. Remove them in **System
Settings > Keyboard > Keyboard Shortcuts > App Shortcuts**.

## Logs

- `~/Library/Logs/Shortstack Daemon.log`: mistakes in the file, keys that could not be
  registered, and apps that were not found or did not open.
- `~/Library/Logs/Shortstack.log`: what the last window action did.
