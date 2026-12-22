# Feature checklist

The features this project set out to copy. Status: ✅ built and checked live, ◐ partial (see LIMITATIONS.md), ✖ not done. "Live" means it ran in the real Omarchy session. "Rendered" means it was loaded from the repo in a throwaway Quickshell (`tools/look-overlay.sh`), checked for QML warnings, and screenshotted.

| Area | Feature | Status | How it was checked |
|---|---|---|---|
| Themes | Light and Dark themes (colors, shell tokens, Hyprland chrome) | ✅ | Applied live through `winarchy mode` and Settings → Personalization |
| | Original ribbon wallpapers | ✅ | Generated at 3840×2400; shown on the live desktop |
| | Set as desktop background: right click a picture in File Explorer or on the desktop | ✅ | File Explorer: in a nested session, the wallpaper changed. Desktop icons: written, not clicked |
| | Manual and auto light/dark | ◐ | Manual switching tested live; the auto timer is written but not observed through a change of hour |
| Typography | Segoe UI Variable if present, else Inter | ✅ | Inter installed; font fallback chain in `Win.qml` |
| Glyphs | Fluent glyphs (MIT) for system icons; colourful file-type icons | ✅ | Rendered |
| Desktop | Home / This PC / Recycle Bin, select, open, drag, rename, delete, menus | ✅ | Live; positions in `~/.config/winarchy/desktop.json` |
| Taskbar | 48 px bottom bar, centred group, pins, running indicators, previews, grouping, jump lists | ✅ | Live |
| | Left alignment | ✅ | Settings → Personalization (moves the widget) |
| Tray | Hidden icons, network, volume, battery, keyboard layout, clock, unread badge, Show desktop | ✅ | Live |
| Start | Search, pinned grid with paging, drag reorder, All apps, Recommended, account and power menus | ✅ | Live (dark and light) |
| Search | Apps, settings, files, folders; best match; keyboard; web only on explicit choice | ✅ | Rendered with a real `fd` query |
| Run | Win + R dialog | ✅ | Rendered |
| Windows | Floating everywhere, Windows caption buttons, title, 8 px corners, soft shadows | ◐ | Live; no hover states (titlebar plugin) |
| Snapping | Win + arrows (halves, quarters, maximize, restore, minimize) | ◐ | Bound live; drag snapping comes from Window Zones |
| | Snap Layouts on hovering maximize | ✖ | Not possible with the titlebar plugin |
| Quick Settings | Wi-Fi list and password, Bluetooth, airplane, night light, DND, accessibility, sliders, output, battery | ✅ | Live, with a scan of 7 real networks |
| Notifications | Grouped cards, dismiss, clear all, DND, calendar | ✅ | Live |
| Task View | Thumbnails, desktops (new, close, rename, switch), move by drag or menu | ✅ | Live |
| File Explorer | OpenXplorer: tabs in title bar, caption buttons, command bar, breadcrumb, nav pane, details | ✅ | Live: opened from Win + E and the desktop, with no duplicate title bar |
| Task Manager | OmaTask: Processes with app icons and End task, Performance graphs, Startup, Services; Fluent light and dark | ✅ | Live: Ctrl + Shift + Esc opens it, a second press brings back the same window (also from minimised); taskbar icon and title "Task Manager" |
| Desktop indicator | Optional numbered desktops at the bottom left (the Omarchy bar's own workspace widget, or your clone of it) | ✅ | Live: `winarchy desktop-indicator on` and Settings > Personalization > Taskbar; kept across mode switches |
| Icons | Win11 icon theme in Windows mode (desktop, taskbar, Start, GTK and Qt apps) | ✅ | Live, light and dark |
| Settings | Ten categories wired to real commands | ✅ | All ten pages rendered with no QML warnings; Personalization used live |
| Shortcuts | Windows profile, with conflicts resolved explicitly (`winarchy keys`) | ✅ | `hyprctl binds` after switching |
| Modes | Windows ⇄ Omarchy with a backup of your own setup | ✅ | Live switch; backup in `~/.local/state/winarchy/omarchy-profile` |
| Install | Installer, dry run, checks, backup, hook validation, uninstaller, updater | ✅ | Real install on this machine; install, switch back and uninstall on a stock user in a nested session |
| One plugin (0.2) | Install with `omarchy plugin add`, first-run question, all panels and taskbar parts, upgrade from the nine plugins, uninstall | ◐ | Omarchy's shell (its `quattro` branch of 22 Dec 2026) in a headless Sway session on x86, with Hyprland, systemd and theme switching stubbed. Not yet run on Hyprland: shortcuts, right-click menus, window previews, the lock screen, `--extras` |
| Lock / login | Lock screen: clock over the wallpaper, then the blurred sign-in with picture, name and password box (with Lock Screen Explorer); login untouched | ✅ / ◐ | Nested session, with a test password: wrong, retried, right, typed straight at the clock, Esc back |
| Low-resource | Omarchy's animation toggle turns off blur and motion; solid surfaces | ✅ | Settings → Accessibility |

## Screenshots (`docs/screenshots/`)
Taken in a nested session with a stock Omarchy user and sample files, so they show no one's own data. Keep it that way when adding more: no real names, documents, notifications or network names.
