# Permission

Shortstack needs your permission to move the windows of other apps, to go back and
forward in them, and to press keys in them. Opening apps, Mission Control and the keys of
menu items work without it.

## Give the permission

The first time you use one of these actions, an alert offers to open System Settings.

1. In the alert, select **Open System Settings**.
2. Go to **Privacy & Security > System & App Protection Override**. Before macOS 27.3,
   the page is called **Accessibility**.
3. Select the **+** button and add `Shortstack.app` from the `Applications` folder in
   your home folder.
4. On macOS 27.3, choose what it may control:
   - **Control of the whole Mac**: one approval for all apps. macOS makes you confirm a
     list of everything such an app could do. Shortstack only moves windows, goes back
     and forward, and presses the keys of `press` lines, but macOS cannot give less.
   - **Chosen apps only**: safer, but you add and approve each app on its own. The cascade
     leaves out the other apps.
5. Press the keys of the action again. It works.

## Renew the permission after an update

The permission belongs to the exact build. After an update that changed the source of
either app or the icon, `shortstack apply` installs another build, and macOS asks again.

1. On the same page of System Settings, select **Shortstack** and then the **-** button.
2. Add the app again, as [above](#give-the-permission).

If neither has changed, `shortstack apply` keeps the app and its permission.

## Why there are two apps

Two apps keep the permission to as little code as possible:

- **Shortstack Daemon** runs in the background and listens for your keys. It needs no
  permission, because macOS only tells it about the keys it registered and about clicks.
- **Shortstack** has the permission. It starts when you press the keys of an action that needs
  it, and then quits.

## What protects the permission

- A program that replaces the app on disk does not get its permission, because the
  permission belongs to the exact build.
- Both apps use the hardened runtime, so that other programs cannot load their code into
  them.
- Another program cannot tell Shortstack what to do. Shortstack ignores its arguments, asks
  the daemon instead, and accepts the answer only from the build of the daemon that it was
  installed with.
- One gap: a program that runs as you can start the daemon again with other shortcuts, and
  so choose what your keys and buttons do, `press` included. Each action still needs you to
  press something.
- Neither app uses the network.
- Shortstack reads the position, size and state of windows, and never their titles or
  contents. It writes its log, and where the filled windows were, in
  `~/Library/Caches/shortstack`.
