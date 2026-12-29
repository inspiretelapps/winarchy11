// Settings that search can find. Each opens a page of Winarchy Settings
// (winarchy.settings) — the same pages its sidebar lists.
.pragma library

var pages = [
  { page: "system", name: "System", icon: "laptop", keywords: "display sound notifications power battery storage about" },
  { page: "bluetooth", name: "Bluetooth & devices", icon: "bluetooth", keywords: "bluetooth devices mouse touchpad keyboard printer pair" },
  { page: "network", name: "Network & internet", icon: "wifi_1", keywords: "wifi wi-fi network internet ethernet vpn airplane proxy dns" },
  { page: "personalization", name: "Personalization", icon: "paint_brush", keywords: "theme dark light mode accent color colour wallpaper background taskbar start transparency animation corners icons" },
  { page: "apps", name: "Apps", icon: "apps", keywords: "apps installed default apps startup uninstall" },
  { page: "accounts", name: "Accounts", icon: "person", keywords: "account user password sign-in fingerprint" },
  { page: "time", name: "Time & language", icon: "globe", keywords: "time date clock timezone language region keyboard layout input" },
  { page: "accessibility", name: "Accessibility", icon: "accessibility", keywords: "accessibility text size contrast motion animation transparency magnifier" },
  { page: "privacy", name: "Privacy & security", icon: "shield", keywords: "privacy security lock firewall encryption" },
  { page: "update", name: "System update", icon: "arrow_sync", keywords: "update upgrade windows update omarchy update packages snapshot" }
]

var settings = [
  { page: "system", section: "display", name: "Display", icon: "desktop", keywords: "display monitor resolution scale scaling brightness night light refresh" },
  { page: "system", section: "sound", name: "Sound", icon: "speaker_2", keywords: "sound volume speakers output input microphone audio" },
  { page: "system", section: "notifications", name: "Notifications", icon: "alert", keywords: "notifications do not disturb focus bell badge" },
  { page: "system", section: "power", name: "Power & battery", icon: "battery_8", keywords: "power battery sleep energy saver profile" },
  { page: "system", section: "about", name: "About", icon: "info", keywords: "about device specifications version rename pc" },
  { page: "network", section: "wifi", name: "Wi-Fi", icon: "wifi_1", keywords: "wifi wireless network" },
  { page: "personalization", section: "colors", name: "Colors", icon: "color", keywords: "colors colours accent dark light mode transparency" },
  { page: "personalization", section: "background", name: "Background", icon: "image", keywords: "background wallpaper desktop picture" },
  { page: "personalization", section: "taskbar", name: "Taskbar", icon: "apps_list", keywords: "taskbar position top bottom notch start button hide alignment left center search task view pinned desktop indicator workspaces numbers" },
  { page: "personalization", section: "mode", name: "Desktop mode (Windows / Omarchy)", icon: "window_apps", keywords: "omarchy tiling mode windows mode desktop profile" },
  { page: "time", section: "keyboard", name: "Keyboard layout", icon: "keyboard", keywords: "keyboard layout input language" },
  { page: "accessibility", section: "text", name: "Text size", icon: "text_font", keywords: "text size font bigger larger" },
  { page: "accessibility", section: "effects", name: "Visual effects", icon: "sparkle", keywords: "animation effects transparency motion" },
  { page: "update", section: "update", name: "Check for updates", icon: "arrow_sync", keywords: "update upgrade check" }
]

function search(query) {
  var q = String(query || "").toLowerCase().trim()
  if (!q) return []
  var all = pages.concat(settings)
  var scored = []
  for (var i = 0; i < all.length; i++) {
    var s = all[i]
    var name = s.name.toLowerCase()
    var score = 0
    if (name.indexOf(q) === 0) score = 3
    else if (name.indexOf(q) >= 0) score = 2
    else if (s.keywords.indexOf(q) >= 0) score = 1
    if (score > 0) scored.push({ item: s, score: score })
  }
  scored.sort(function(a, b) { return b.score - a.score })
  return scored.slice(0, 6).map(function(x) { return x.item })
}
