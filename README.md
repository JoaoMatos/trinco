# Trinco

A small macOS menu bar app that does a few things well. *Trinco* is Portuguese for a door latch.

![The Trinco panel with shortcuts, Keep Awake and tools, next to Clipboard History](docs/panel-and-clipboard.jpg)

- **Hyper Key**: hold Caps Lock for ⌃⌥⇧⌘. Tapping it alone does nothing, or can send Escape or switch Caps Lock.
- **Shortcuts**: hold Caps Lock and press a key you choose to:
  - open an app, a file or a folder. If the app is already in front, the same key hides it.
  - make the window in front full screen, or fill the screen with it. Press again to undo.
  - use any of the tools below.
- **Clipboard History**: find something you copied before and paste it with Return. Off until you turn it on.
- **Copy Text from Screen**: select a part of the screen, and the text in it is copied.
- **Pick Color**: click anywhere to copy its color code, such as `#3A7BFF`.
- **Processes and Ports**: find a process by name, folder or port (`3000`, or `:3000` for ports only) and quit it with
  Return, or force it to quit with ⌥Return.
- **Keep Awake**: stop the Mac from sleeping when idle, for a set time or until you turn it off. Also available as a Spotlight action.

Every tool opens from the menu bar panel, from Spotlight, or with a shortcut you choose.

<img src="docs/ports.jpg" width="600" alt="The Ports window, listing which process uses each port and the folder it runs in">

No dependencies, no network code, no telemetry. The code that handles keystrokes is in
[`KeyboardTap.swift`](Trinco/Features/HyperKey/KeyboardTap.swift) and [`Core`](Core/Sources/TrincoCore).
It changes events as they pass and never records what you type.

This is a personal project, shared as is. Issues and pull requests may go unanswered.

## Install

Requires macOS 26 or later. In Terminal:

```sh
curl -fsSL https://raw.githubusercontent.com/JoaoMatos/trinco/main/scripts/install.sh | bash
```

Run the same line again to update. [The script](scripts/install.sh) downloads the latest release, checks its
signature, puts Trinco in Applications and opens it. Your shortcuts and the permission are kept.

Trinco is not notarised by Apple, because that needs a paid developer account. macOS therefore blocks a copy
downloaded with a browser, but not one installed this way. If you would rather not trust a stranger's build,
[build it yourself](#build-it-yourself).

### First steps

1. Turn off the Hyper Key in Raycast, Karabiner or similar apps. Only one can own Caps Lock.
2. Choose **Give Permission…** in the window that opens, and turn on Trinco in System Settings.
3. In **Settings › Shortcuts**, choose **Add App…**, or **Choose Key** next to a tool, then press the key you want.

To see that window again, choose **Settings…** in the menu bar panel or open Trinco a second time.

### The permission

Changing what a key does requires a setting in Privacy & Security that Apple keeps renaming: *Accessibility* in
macOS 26, *Device Control and Data Access* in macOS 27.0 to 27.2, and *System & App Protection Override* from 27.3.
macOS describes it in broad terms because it is the same permission used by apps that control the whole Mac.
Trinco uses it for the keyboard, to resize the window in front when you press a key you chose for that, and to paste
from Clipboard History. It never reads what is in a window.

Copy Text from Screen also needs *Screen & System Audio Recording*, and asks for it the first time you use it. macOS may
ask you to confirm it again now and then. The other features work without it.

### What it keeps

- **Clipboard History** is off at first. When on, it keeps up to 300 things you copied for 1, 7 or 30 days, in
  `~/Library/Application Support/io.github.joaomatos.trinco`. Only your user account can read the files, and they stay out
  of Time Machine, but they are not encrypted by Trinco. Turning it off deletes them.
- It leaves out what apps mark as private, and anything copied while a known password app is in front. A password copied
  from somewhere else, such as a web page or a text file, is kept like any other text. Delete it with ⌘⌫.
- **Copy Text from Screen** reads the text on your Mac and deletes the picture right after.

### Remove

Quit Trinco from its panel, which gives Caps Lock back, and move it from Applications to the Bin.
Then remove it from the permission's list in System Settings.

## Good to know

- Shortcuts are ordinary macOS global shortcuts for ⌃⌥⇧⌘ and a key, so they also work over Screen Sharing.
  Caps Lock itself does not: it is remapped only on keyboards connected to the Mac that runs Trinco.
- If you hear the alert sound, either no app uses that Caps Lock combination, or the window in front cannot be
  resized or has no full screen mode.
- Password fields and some terminals turn on *secure input*, which hides the keyboard from other apps. Trinco then
  uses a second route for its own shortcuts, but Caps Lock cannot act as ⌃⌥⇧⌘ for other apps.
- For halves, quarters and other window positions, see **Window › Move & Resize** in any app. macOS has shortcuts for them.
- Text copied from the screen is usually exact, but check code: `!`, `l`, `I`, `1` and `O`, `0` can be confused.
- Trinco checks every few seconds that each keyboard still has its mapping, and restores it if another app cleared it.
- The process list shows only your own processes. Those of the system need an administrator to quit, so they are left out.
  Quitting an app from the list lets it ask about unsaved changes. Forcing it does not.
- Closing the lid still puts a laptop to sleep.
- Turn off Hyper Key or quit Trinco before removing its permission in System Settings.

### If something goes wrong

Trinco notes what it does in the macOS log: when Caps Lock goes down and up, which kind of shortcut ran, and which
app turned on secure input. It never notes other keys.

```sh
/usr/bin/log show --last 5m --style compact --predicate 'subsystem == "io.github.joaomatos.trinco"'
```

If Trinco crashes, Caps Lock does nothing until you open it again or restart the Mac. To fix it by hand
(this also clears key mappings made by other tools):

```sh
hidutil property --set '{"UserKeyMapping":[]}'
```

## Build it yourself

Requires Xcode 26.

```sh
git clone https://github.com/JoaoMatos/trinco.git && cd trinco
scripts/setup-signing.sh   # once: a signing certificate that stays on your Mac
scripts/build.sh           # runs the tests and creates build/Trinco.app
```

Then move `build/Trinco.app` to Applications and open it. The signing script is optional. Without it, macOS treats
every build as a new app and you have to give the permission again.

### Adding a feature

Each feature is a folder in `Trinco/Features` with its own model and views: a `FeatureCard` for `PanelView.swift` and,
if it needs them, options for `SettingsView.swift`. Spotlight actions go in `TrincoShortcuts.swift`.
A tool is a case in `ShortcutAction.swift`, which puts it in the panel and in Settings. If it needs a window, use
`FloatingWindow.swift`. If it has none, confirm that it worked with `Toast.swift`.
Features must not use the keyboard code in `HyperKey`, and ask for a permission only when turned on.

The panel follows the style of Control Center, and settings use a standard Mac settings window.
Use system controls, fonts, colours and symbols, so Trinco changes with macOS.

Interface text is in English in the code and translated in `Localizable.xcstrings`.

### Releasing

`scripts/release.sh 0.2.0` builds the current commit and publishes it. A fork needs its own certificate, so change
the signature and address in `scripts/install.sh`.

Keep a private backup of `~/.config/trinco-signing`. Without that key, updates get a new signature: the installer
refuses them until it is changed, and everyone has to give the permission again. Never commit or share it, because
anything signed with it could pass for Trinco.

## Licence

[MIT](LICENSE)
