# Trinco

A small macOS menu bar app that does a few things well. *Trinco* is Portuguese for a door latch.

- **Hyper Key**: hold Caps Lock for ⌃⌥⇧⌘, tap it for Escape.
- **Keep Awake**: stop the Mac from sleeping when idle, for a set time or until you turn it off. Also available as a Spotlight action.

No dependencies, no network code, no telemetry. The code that handles keystrokes is in
[`KeyboardTap.swift`](Trinco/Features/HyperKey/KeyboardTap.swift) and [`Core`](Core/Sources/TrincoCore).
It changes events as they pass and never records them.

This is a personal project, shared as is. Issues and pull requests may go unanswered.

## Install

Requires macOS 26 or later, and Xcode 26 to build.

```sh
scripts/setup-signing.sh   # once: a signing certificate that stays on your Mac
scripts/build.sh           # creates build/Trinco.app
```

Move `Trinco.app` to Applications, open it, and choose **Give Permission…** in the window that appears.
To see that window again, choose **Settings…** in the menu or open Trinco a second time.

The first script is optional. Without it, macOS treats every build as a new app and you have to give the permission again.

### The permission

Changing what a key does requires the setting that macOS 26 calls *Accessibility* and macOS 27.3 calls
*System & App Protection Override*. macOS describes it in broad terms because it is the same
permission used by apps that control the whole Mac. Trinco uses it only for the keyboard.

## Good to know

- Hyper Key does not work in password fields. macOS hides the keyboard from other apps there.
- Turn off the Hyper Key in Raycast, Karabiner or similar apps first. Only one can own Caps Lock.
- Turn off Hyper Key or quit Trinco before removing its permission in System Settings.
- If Trinco crashes, Caps Lock does nothing until you open it again or restart the Mac. To fix it by hand
  (this also clears key mappings made by other tools):

  ```sh
  hidutil property --set '{"UserKeyMapping":[]}'
  ```

- Closing the lid still puts a laptop to sleep.

## Adding a feature

Each feature is a folder in `Trinco/Features` with its own model and two small views: menu items for
`MenuView.swift` and, if it needs them, options for `SettingsView.swift`. Spotlight actions go in `TrincoShortcuts.swift`.
Features must not use the keyboard code in `HyperKey`, and ask for a permission only when turned on.

The interface follows Apple's [Human Interface Guidelines](https://developer.apple.com/design/human-interface-guidelines/the-menu-bar#Menu-bar-extras):
a real menu rather than a custom panel, a standard settings window, and only system controls, fonts and colours.

Interface text is in English in the code and translated in `Localizable.xcstrings`.

## Licence

[MIT](LICENSE)
