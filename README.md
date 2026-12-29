# Trinco

A small macOS menu bar app that does a few things well. *Trinco* is Portuguese for a door latch.

- **Hyper Key**: hold Caps Lock for ⌃⌥⇧⌘. Tapping it can send Escape, switch Caps Lock, or do nothing.
- **Shortcuts**: hold Caps Lock and press a key to open an app, a file or a folder.
  If the app is already in front, the same key hides it.
  A key can also make the window in front full screen, or fill the screen with it. Press it again to undo.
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
To see that window again, choose **Settings…** in the menu bar panel or open Trinco a second time.

The first script is optional. Without it, macOS treats every build as a new app and you have to give the permission again.

### The permission

Changing what a key does requires the setting that macOS 26 calls *Accessibility* and macOS 27.3 calls
*System & App Protection Override*. macOS describes it in broad terms because it is the same
permission used by apps that control the whole Mac. Trinco uses it for the keyboard, and to resize the window
in front when you press a key you chose for that. It never reads what is in a window.

## Good to know

- Shortcuts are ordinary macOS global shortcuts for ⌃⌥⇧⌘ and a key, so they also work over Screen Sharing.
  Caps Lock itself does not: it is remapped only on keyboards connected to the Mac that runs Trinco.
- If you hear the alert sound, no app uses that Caps Lock combination. That is macOS, not Trinco.
- Hyper Key does not work in password fields. macOS hides the keyboard from other apps there.
- Turn off the Hyper Key in Raycast, Karabiner or similar apps first. Only one can own Caps Lock.
  Trinco checks every few seconds that each keyboard still has its mapping, and restores it if another app cleared it.
- Turn off Hyper Key or quit Trinco before removing its permission in System Settings.
- If Trinco crashes, Caps Lock does nothing until you open it again or restart the Mac. To fix it by hand
  (this also clears key mappings made by other tools):

  ```sh
  hidutil property --set '{"UserKeyMapping":[]}'
  ```

- Closing the lid still puts a laptop to sleep.

## Adding a feature

Each feature is a folder in `Trinco/Features` with its own model and two small views: a `FeatureCard` for
`PanelView.swift` and, if it needs them, options for `SettingsView.swift`. Spotlight actions go in `TrincoShortcuts.swift`.
Features must not use the keyboard code in `HyperKey`, and ask for a permission only when turned on.

The panel follows the style of Control Center, and settings use a standard Mac settings window.
Use system controls, fonts, colours and symbols, so Trinco changes with macOS.

Interface text is in English in the code and translated in `Localizable.xcstrings`.

## Licence

[MIT](LICENSE)
