-- Winarchy 11 Light: Windows 11 window chrome for Hyprland.
--   * 8px rounded corners, a 1px understated border, darker when focused
--   * large soft shadows, a touch heavier on the active window
--   * Fluent motion: windows fade and scale in from 95%, ease-out, ~200ms
-- Behaviour (floating, taskbar, bindings) lives in Winarchy's Windows mode,
-- not here, so this theme also looks right with Omarchy's tiling.

local active_border_color = "rgba(00000038)"
local inactive_border_color = "rgba(0000001c)"

hl.config({
  general = {
    border_size = 1,
    col = {
      active_border = active_border_color,
      inactive_border = inactive_border_color,
    },
  },

  group = {
    col = {
      border_active = active_border_color,
      border_inactive = inactive_border_color,
    },
  },

  decoration = {
    rounding = 8,
    rounding_power = 2.0,
    shadow = {
      enabled = true,
      range = 32,
      render_power = 3,
      offset = "0 8",
      color = "rgba(00000027)",
      color_inactive = "rgba(00000016)",
    },
  },
})

-- Fluent motion: restrained, ease-out, no bounce.
hl.curve("fluentDecel", { type = "bezier", points = { { 0.1, 0.9 }, { 0.2, 1.0 } } })
hl.curve("fluentAccel", { type = "bezier", points = { { 0.7, 0.0 }, { 1.0, 0.5 } } })
hl.animation({ leaf = "windowsIn", enabled = true, speed = 2.0, bezier = "fluentDecel", style = "popin 95%" })
hl.animation({ leaf = "windowsOut", enabled = true, speed = 1.5, bezier = "fluentAccel", style = "popin 95%" })
hl.animation({ leaf = "windowsMove", enabled = true, speed = 2.0, bezier = "fluentDecel" })
hl.animation({ leaf = "fadeIn", enabled = true, speed = 2.0, bezier = "fluentDecel" })
hl.animation({ leaf = "fadeOut", enabled = true, speed = 1.5, bezier = "fluentAccel" })
hl.animation({ leaf = "border", enabled = true, speed = 1.0, bezier = "fluentDecel" })
