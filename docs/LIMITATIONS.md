# Known limitations

These are honest notes from building and testing on Omarchy 4.6.0 (Hyprland 0.57, Quickshell 0.3) on an M4 MacBook.

## Window chrome
- **No red hover on the close button and no hover backgrounds on caption buttons.** Omarchy's titlebar plugin draws buttons without hover states. Adding them needs a fork of `omarchy-hyprland-titlebars`, which this project doesn't ship.
- **Snap Layouts on hovering maximize is not available** for the same reason: the titlebar plugin has no hover events. The Windows-style layout panel from the Window Zones plugin (drag a window to the top centre) is the stand-in.
- **File Explorer needs OpenXplorer**, built from source with a small local patch (caption buttons with a working Minimize, This PC and Recycle Bin from the command line, Set as desktop background, Recent files below Gallery, coloured drive pictures). Without it, folders open in Folio, which doesn't look like Explorer.
- **Task Manager needs OmaTask**, built from source with a local patch. It is not a pixel copy of Windows': no App history, Users or Details tabs, no heat-shaded usage cells, and its rail icons are Material glyphs rather than Fluent ones. It picks the icon theme when it starts, so a light/dark switch shows in its app icons from the next launch. Omarchy's bar has no menu of its own on empty space, so the taskbar widget stretches under it and offers Task Manager and Taskbar settings on a right click. Task Manager is also in Start's right-click menu, as on Windows (Win + X). Without OmaTask, btop opens.
- **App icons with no Win11 version** keep their own icons, as with a user's own papercraft icons, e.g. Write.
- **Apps that draw their own frame** (Chromium/Chrome with its own title bar, a patched Folio) keep their own buttons. Those may be macOS-style if the app is set up that way.
- **The notch's width is not always known.** Omarchy lists each panel's notch height, but not every width; Winarchy then takes 370 panel pixels. `notch-width` under `[bar]` in `~/.config/omarchy/shell.toml` (logical pixels) corrects it. Nothing can be drawn in the notch, so Search there is a click area, not a visible box.
- **Minimise has no "fly to the taskbar" animation.** Hyprland has no such animation hook.

## Shell
- **Editing a plugin needs a shell restart** (`omarchy restart shell`) when the change touches the shared `winarchy-common` module. The shell caches QML modules, so a plugin reload alone keeps the old one.
- **Other bar widgets are hidden in Windows mode.** The bar holds the taskbar, the keyboard-layout indicator and the Winarchy tray. App tray icons (StatusNotifier) still appear in the hidden-icons flyout, and Omarchy mode restores your full bar.
- **Taskbar previews show a single live thumbnail per window.** Minimised windows show their app icon, because Hyprland doesn't render windows on the hidden special workspace.
- **Notification actions** aren't offered from the centre. Omarchy's daemon only exposes acting on the newest notification. Clicking a card opens its app.
- **The Settings window appears in the taskbar under Quickshell's app id**, so it uses a generic icon.

## Desktop
- Desktop files live in `~/Desktop`. When the XDG desktop folder is the home folder (as on stock Omarchy), Winarchy uses `~/Desktop` anyway, so that the home folder isn't spread across the desktop.
- In Windows mode `folio` on PATH is a small wrapper (`~/.local/bin/folio`) that sends folders to File Explorer, so Omarchy's own scripts and the Files entry in Start open it too. Folio itself is still at its full path (`/usr/bin/folio`). Omarchy mode removes the wrapper.
- The Recycle Bin opens OpenXplorer's Recycle Bin (`trash:///`, with Restore). With Folio it opens the trash folder.

## System
- **Login screen:** not restyled; the login manager is left alone. The **lock screen** looks like Windows 11's only with [Lock Screen Explorer](https://github.com/SirJul1337/omarchy-lock-explorer) installed, because Omarchy's own takes no designs. Winarchy only draws it: the plugin reads and checks the password. It has no widgets and no PIN. The power button is the plugin's and off until you turn it on (`omarchy-shell lock setPowerActions on`).
- **Display scale and language changes** run Omarchy's own commands. Some need you to sign in again before every app picks them up.
- **Accent colour** follows the theme (blue). Changing it would mean regenerating the theme, which Settings doesn't offer.
- **Auto light/dark** switches at fixed hours (07:00 / 19:00, `lightFrom`/`darkFrom` in `~/.config/winarchy/settings.json`), checked every 15 minutes by a user timer. It doesn't use sunrise and sunset.
- **High contrast** has no dedicated mode. Text size, magnifier, transparency and animation toggles are available.

## Not tested
- External monitors and fractional scales other than 2.0 (this machine has one display at 2.0).
- A fresh Omarchy install on real hardware. Install, Windows mode, light and dark, the switch back and the uninstaller were run on a stock Omarchy 4.6 user in an isolated nested session, without Wi-Fi, Bluetooth, sound or systemd.
