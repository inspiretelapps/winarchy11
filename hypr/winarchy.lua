-- Winarchy 11: the Windows mode of Omarchy's Hyprland config.
--
-- Loaded from ~/.config/hypr/hyprland.lua by two guarded lines the installer
-- adds (and the uninstaller removes):
--
--   local winarchy_ok, winarchy = pcall(require, "hypr.winarchy") -- winarchy
--   if winarchy_ok then winarchy.install() end                    -- winarchy
--   ...before require("default.hypr.omarchy")...
--   if winarchy_ok then winarchy.apply() end                      -- winarchy
--
-- Everything here is inert unless ~/.local/state/winarchy/mode says
-- "windows", so `winarchy mode omarchy` (or deleting that file) and a
-- Hyprland reload give back the plain Omarchy desktop.
--
-- In Windows mode it:
--   * gives the titlebars Windows' minimize / maximize / close on the right,
--     without Omarchy's tile button (Super + T still tiles a window),
--   * binds the Windows shortcuts (see BINDS below),
--   * snaps the active window with Super + arrows,
--   * blurs Winarchy's flyouts behind their acrylic,
--   * squares the corners of maximized windows,
--   * takes the shadow off windows that stand edge to edge.

local M = {}

local HOME = os.getenv("HOME") or ""
local STATE_HOME = os.getenv("XDG_STATE_HOME") or (HOME .. "/.local/state")
local MODE_FILE = STATE_HOME .. "/winarchy/mode"

local function read_mode()
  local file = io.open(MODE_FILE, "r")
  if not file then return "omarchy" end
  local mode = (file:read("*l") or ""):gsub("%s+", "")
  file:close()
  return mode
end

function M.active()
  return read_mode() == "windows"
end

-- ------------------------------------------------------------- titlebar
-- Omarchy adds its titlebar buttons while default.hypr.omarchy loads, and the
-- titlebar plugin cannot remove a button once added. install() runs before
-- that and takes the buttons' actions instead of letting them be added;
-- apply() adds Windows' three afterwards. Another wrapper installed after
-- this one (a macOS-style one, say) only ever reaches this one, so in Windows
-- mode its buttons are swallowed too and Windows' are the ones drawn.
local actions = {}
local original

function M.install()
  if not M.active() then return end
  local bars = hl.plugin and hl.plugin.hyprbars
  if not (bars and bars.add_button) then return end
  original = bars.add_button
  pcall(function()
    bars.add_button = function(button)
      if type(button) == "table" and button.shape and button.action and not actions[button.shape] then
        actions[button.shape] = button.action
      end
    end
  end)
end

local window = [[window = "address:%WINDOW%"]]

local function titlebars()
  local bars = hl.plugin and hl.plugin.hyprbars
  if not (bars and original) then return end
  pcall(function() bars.add_button = original end)

  hl.config({
    plugin = {
      hyprbars = {
        bar_height = 32,
        bar_text_font = "Segoe UI Variable Text, Segoe UI, Inter Variable, Inter, Adwaita Sans, sans-serif",
        bar_text_size = 11,
        bar_text_align = "left",
        bar_title_enabled = true,
        bar_buttons_alignment = "right",
        bar_padding = 12,
        bar_button_padding = 14,
        button_rounding = 0,
        icon_on_hover = false,
      },
    },
  })

  -- Windows draws its caption buttons on the right, close outermost. With
  -- right alignment the first button added sits furthest right.
  -- The glyphs take the theme's title colour: dark on Winarchy Light, light
  -- on Dark. get_config gives it as "0xAARRGGBB" (a table in older builds).
  local text = hl.get_config("plugin.hyprbars.col.text")
  if type(text) == "table" then text = text.str or text.value end
  if type(text) == "number" then text = string.format("0x%08X", text) end
  local fg = (type(text) == "string" and text ~= "") and text or "rgba(ffffffcc)"
  local buttons = {
    { shape = "close", icon = "✕", action = actions.close
        or "hyprctl dispatch 'hl.dsp.window.close({ " .. window .. " })'" },
    { shape = "maximize", icon = "□", action = actions.maximize
        or "hyprctl dispatch 'hl.dsp.window.fullscreen({ mode = \"maximized\", action = \"toggle\", " .. window .. " })'" },
    -- Omarchy's minimize needs its dock; Winarchy's taskbar brings it back.
    { shape = "minimize", icon = "—", action = "winarchy minimize %WINDOW%" },
  }
  for _, button in ipairs(buttons) do
    original({
      bg_color = "rgba(00000000)",
      fg_color = fg,
      size = 16,
      icon = button.icon,
      shape = button.shape,
      action = button.action,
    })
  end
end

-- ------------------------------------------------------------- snapping
-- Super + arrows, as on Windows: left / right take a half, up from a half
-- takes the top quarter and otherwise maximizes, down from maximized
-- restores, from a quarter goes back to the half, and otherwise minimizes.
-- A window remembers where it was before it snapped, and goes back there.
local snapped = {}   -- address -> { zone = "left" | ..., home = { x, y, w, h } }
local TITLEBAR = 32

local function usable_area(monitor)
  local width = math.floor(monitor.width / monitor.scale + 0.5)
  local height = math.floor(monitor.height / monitor.scale + 0.5)
  if (monitor.transform or 0) % 2 == 1 then width, height = height, width end
  local reserved = monitor.reserved or {}
  return {
    x = (monitor.x or 0) + (reserved.left or 0),
    y = (monitor.y or 0) + (reserved.top or 0),
    width = width - (reserved.left or 0) - (reserved.right or 0),
    height = height - (reserved.top or 0) - (reserved.bottom or 0),
  }
end

local function gap()
  local value = hl.get_config("general.gaps_out")
  if type(value) == "table" then value = value.top or value[1] or 0 end
  return tonumber(value) or 0
end

local function place(win, box)
  local titlebar = (hl.plugin and hl.plugin.hyprbars) and TITLEBAR or 0
  hl.dispatch(hl.dsp.window.resize({ x = box.width, y = box.height - titlebar, relative = false, window = win }))
  hl.dispatch(hl.dsp.window.move({ x = box.x, y = box.y + titlebar, relative = false, window = win }))
end

local function zone_box(area, zone)
  local g = gap()
  local half_w = math.floor((area.width - 3 * g) / 2)
  local half_h = math.floor((area.height - 3 * g) / 2)
  local left, right = area.x + g, area.x + 2 * g + half_w
  local top, bottom = area.y + g, area.y + 2 * g + half_h
  local full_h = area.height - 2 * g
  local boxes = {
    left = { x = left, y = top, width = half_w, height = full_h },
    right = { x = right, y = top, width = half_w, height = full_h },
    ["top-left"] = { x = left, y = top, width = half_w, height = half_h },
    ["top-right"] = { x = right, y = top, width = half_w, height = half_h },
    ["bottom-left"] = { x = left, y = bottom, width = half_w, height = half_h },
    ["bottom-right"] = { x = right, y = bottom, width = half_w, height = half_h },
  }
  return boxes[zone]
end

local function maximized(win)
  return (win.fullscreen or 0) == 1
end

local function snap(direction)
  return function()
    local win = hl.get_active_window()
    if not win or not win.monitor then return end
    local target = "address:" .. win.address
    if not win.floating then
      -- A tiled window moves within the tiling, as Omarchy does.
      local dir = ({ left = "l", right = "r", up = "u", down = "d" })[direction]
      hl.dispatch(hl.dsp.window.move({ direction = dir, window = target }))
      return
    end

    local state = snapped[win.address]
    local zone = state and state.zone or nil
    local function remember()
      if not state then
        state = { home = { x = win.at.x, y = win.at.y, width = win.size.x, height = win.size.y } }
        snapped[win.address] = state
      end
    end
    local function restore()
      if state then
        local titlebar = (hl.plugin and hl.plugin.hyprbars) and TITLEBAR or 0
        hl.dispatch(hl.dsp.window.resize({ x = state.home.width, y = state.home.height, relative = false, window = target }))
        hl.dispatch(hl.dsp.window.move({ x = state.home.x, y = state.home.y, relative = false, window = target }))
        snapped[win.address] = nil
      end
    end
    local function go(z)
      remember()
      state.zone = z
      place(target, zone_box(usable_area(win.monitor), z))
    end

    if maximized(win) then
      hl.dispatch(hl.dsp.window.fullscreen({ mode = "maximized", action = "unset", window = target }))
      if direction == "left" or direction == "right" then go(direction) end
      return
    end

    if direction == "left" then
      if zone == "right" then restore()
      elseif zone == "top-right" then go("top-left")
      elseif zone == "bottom-right" then go("bottom-left")
      else go("left") end
    elseif direction == "right" then
      if zone == "left" then restore()
      elseif zone == "top-left" then go("top-right")
      elseif zone == "bottom-left" then go("bottom-right")
      else go("right") end
    elseif direction == "up" then
      if zone == "left" then go("top-left")
      elseif zone == "right" then go("top-right")
      elseif zone == "bottom-left" then go("left")
      elseif zone == "bottom-right" then go("right")
      else
        hl.dispatch(hl.dsp.window.fullscreen({ mode = "maximized", action = "set", window = target }))
      end
    elseif direction == "down" then
      if zone == "left" then go("bottom-left")
      elseif zone == "right" then go("bottom-right")
      elseif zone == "top-left" then go("left")
      elseif zone == "top-right" then go("right")
      elseif zone then restore()
      else
        hl.exec_cmd("winarchy minimize " .. win.address)
      end
    end
  end
end

-- ---------------------------------------------------------------- binds
local function shell(id, payload)
  return "omarchy-shell shell toggle " .. id .. " '" .. (payload or "{}") .. "'"
end

-- Windows' shortcuts, over whatever Omarchy (or the user) bound to the same
-- keys. `winarchy keys` lists them, and what each one replaced.
local BINDS = {
  { "SUPER + Super_L", "Start", shell("winarchy.start", '{"mode":"start"}'), { release = true } },
  { "SUPER + S", "Search", shell("winarchy.start", '{"mode":"search"}') },
  { "SUPER + Q", "Search", shell("winarchy.start", '{"mode":"search"}') },
  { "SUPER + R", "Run", shell("winarchy.start", '{"mode":"run"}') },
  { "SUPER + E", "File Explorer", "winarchy files" },
  { "SUPER + I", "Settings", shell("winarchy.settings", "{}") },
  { "SUPER + A", "Quick Settings", shell("winarchy.quicksettings", "{}") },
  { "SUPER + N", "Notifications and calendar", shell("winarchy.notifcenter", "{}") },
  { "SUPER + D", "Show desktop", "winarchy show-desktop" },
  { "SUPER + L", "Lock", "omarchy-system-lock" },
  { "SUPER + TAB", "Task View", shell("winarchy.taskview", "{}") },
  { "ALT + F4", "Close window", hl.dsp.window.close() },
  { "CTRL + SHIFT + Escape", "Task Manager", "winarchy taskmgr" },
  { "SUPER + SHIFT + S", "Screenshot selection", "omarchy-capture-screenshot region" },
  { "SUPER + M", "Minimize window", "winarchy minimize" },
  { "SUPER + LEFT", "Snap left", snap("left") },
  { "SUPER + RIGHT", "Snap right", snap("right") },
  { "SUPER + UP", "Maximize or snap up", snap("up") },
  { "SUPER + DOWN", "Restore, snap down or minimize", snap("down") },
  { "SUPER + CTRL + LEFT", "Previous desktop", hl.dsp.focus({ workspace = "m-1" }) },
  { "SUPER + CTRL + RIGHT", "Next desktop", hl.dsp.focus({ workspace = "m+1" }) },
  { "SUPER + CTRL + D", "New desktop", "winarchy desktop new" },
  { "SUPER + CTRL + F4", "Close desktop", "winarchy desktop close" },
  -- What Windows mode took from Omarchy, on keys Windows leaves free.
  { "SUPER + ALT + L", "Tile or float this workspace", "omarchy-hyprland-workspace-layout-toggle" },
  { "SUPER + CTRL + SPACE", "Omarchy menu", "omarchy-menu" },
  { "SUPER + CTRL + S", "Toggle scratchpad", hl.dsp.workspace.toggle_special("scratchpad") },
}

local function binds()
  local profile = os.getenv("WINARCHY_KEYS")
  if profile == "omarchy" then return end
  -- wtype (clipboard managers paste with it) puts the first key it sends on
  -- keycode 9, a real keyboard's Escape, and Hyprland matches binds by keycode:
  -- its Ctrl+Shift+V would open Task Manager. Match its keys by symbol.
  pcall(hl.device, { name = "hl-virtual-keyboard-wtype", resolve_binds_by_sym = true })
  for _, b in ipairs(BINDS) do
    local ok = pcall(o.rebind, b[1], b[2], b[3], b[4])
    if not ok then pcall(hl.bind, b[1], type(b[3]) == "string" and hl.dsp.exec_cmd(b[3]) or b[3], b[4] or {}) end
  end
end

-- ------------------------------------------------------------ look & feel
local function animations_off()
  local flag = io.open(STATE_HOME .. "/omarchy/toggles/hypr/no-animations.lua", "r")
  if flag then flag:close() return true end
  return false
end

local function looks()
  -- Acrylic needs blur, which Omarchy only turns on for its glassy bar. The
  -- low-resource setting (Omarchy's animations toggle) and software
  -- rendering keep it off: menus are then solid tinted surfaces.
  local software = o.software_rendering_defaults and o.software_rendering_defaults()
  hl.config({
    decoration = {
      blur = {
        enabled = not software and not animations_off(),
        size = 10,
        passes = 3,
        new_optimizations = true,
        xray = false,
        contrast = 1.0,
        brightness = 1.0,
        noise = 0.02,
        vibrancy = 0.2,
        vibrancy_darkness = 0.2,
        popups = true,
      },
    },
  })

  -- Blur what is behind Winarchy's flyouts and the taskbar.
  hl.layer_rule({ match = { namespace = "^winarchy-.*$" }, blur = true, ignore_alpha = 0.5 })
  -- Start and Run show at once: no fade-in from Hyprland on top of their own.
  hl.layer_rule({ match = { namespace = "^winarchy-(start|run)$" }, no_anim = true, animation = "none" })
  hl.layer_rule({ match = { namespace = "^omarchy-bar$" }, blur = true, ignore_alpha = 0.3 })

  -- Maximized windows fill the work area edge to edge, with square corners.
  hl.window_rule({ match = { fullscreen_state_internal = 1 }, rounding = 0 })

  -- File Explorer (OpenXplorer) draws Windows' title bar itself: tabs in it,
  -- caption buttons with the red close hover. No second bar from Hyprland.
  hl.window_rule({ match = { class = "^io\\.winspace\\.Development$" }, ["hyprbars:no_bar"] = true })
end

-- ------------------------------------------------------------ side by side
-- Two windows snapped next to each other read as one surface: a shadow from
-- one onto the other only dirties the seam. Hyprland cannot draw a shadow on
-- some sides of a window, so windows that share an edge have none, through a
-- tag and a rule. It tells Lua nothing about a window being moved or resized,
-- so a timer looks, and only while a visible desktop holds two windows.
local TOUCHING = "winarchy-side-by-side"
local CHECK_MS = 250

local function tagged(win, tag)
  for _, t in ipairs(win.tags or {}) do
    if t == tag or t == tag .. "*" then return true end
  end
  return false
end

local function frame(win)
  return { left = win.at.x, top = win.at.y, right = win.at.x + win.size.x, bottom = win.at.y + win.size.y }
end

-- Sharing an edge: one ends where the other begins, with the snapping gap
-- between them at most, along a real length and not just at a corner.
local function touching(a, b, slack)
  local function meets(x, y) return math.abs(x - y) <= slack end
  local rows = math.min(a.bottom, b.bottom) - math.max(a.top, b.top)
  local columns = math.min(a.right, b.right) - math.max(a.left, b.left)
  if rows > 40 and (meets(a.right, b.left) or meets(b.right, a.left)) then return true end
  if columns <= 40 then return false end
  -- A titlebar sits above the window's own box; not every window has one.
  return meets(a.bottom, b.top) or meets(b.bottom, a.top)
    or meets(a.bottom, b.top - TITLEBAR) or meets(b.bottom, a.top - TITLEBAR)
end

local function side_by_side()
  local shown = {}
  for _, win in ipairs(hl.get_windows()) do
    if win.mapped and not win.hidden and win.floating and win.workspace and win.workspace.visible then
      local id = win.workspace.id
      shown[id] = shown[id] or {}
      table.insert(shown[id], { win = win, box = frame(win) })
    end
  end

  local slack, several = gap() + 4, false
  for _, list in pairs(shown) do
    if #list > 1 then several = true end
    for i, one in ipairs(list) do
      local on = false
      for j, other in ipairs(list) do
        if i ~= j and touching(one.box, other.box, slack) then on = true break end
      end
      if on ~= tagged(one.win, TOUCHING) then
        hl.dispatch(hl.dsp.window.tag({ tag = (on and "+" or "-") .. TOUCHING, window = "address:" .. one.win.address }))
      end
    end
  end
  return several
end

local function seams()
  hl.window_rule({ match = { tag = TOUCHING }, no_shadow = true })
  local timer
  local function check()
    local ok, several = pcall(side_by_side)
    timer:set_enabled(ok and several)
  end
  timer = hl.timer(check, { type = "repeat", timeout = CHECK_MS })
  for _, event in ipairs({ "window.open", "window.destroy", "window.move_to_workspace", "window.update_state", "workspace.active", "window.active" }) do
    hl.on(event, function() timer:set_enabled(true) end)
  end
end

function M.apply()
  if not M.active() then return end
  pcall(titlebars)
  pcall(binds)
  pcall(looks)
  pcall(seams)
end

return M
