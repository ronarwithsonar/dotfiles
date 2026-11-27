-- WezTerm config, shared by macOS and Windows (step 8).
-- macOS: ~/.config/wezterm -> ~/dotfiles/wezterm (config-links.nix).
-- Windows: %USERPROFILE%\.wezterm.lua is a copy made by windows-files.nix on each switch
-- (auto-reloads). Edit this file, not the Windows copy: an edit there stops the next switch.
-- The tab-bar status bar (Option B) lives on branch wezterm-statusbar, not here.

local wezterm = require 'wezterm'
local act = wezterm.action
local config = wezterm.config_builder()

local is_windows = wezterm.target_triple:find 'windows' ~= nil
local is_mac = wezterm.target_triple:find 'darwin' ~= nil

---------------------------------------------------------------------------
-- General
---------------------------------------------------------------------------
config.automatically_reload_config = true
config.term = 'xterm-256color'
config.hide_tab_bar_if_only_one_tab = true
config.use_fancy_tab_bar = false

---------------------------------------------------------------------------
-- Font + cursor (blinking beam)
---------------------------------------------------------------------------
config.font = wezterm.font('CaskaydiaCove Nerd Font', { weight = 'DemiLight' })
config.font_size = is_windows and 11 or 14

config.default_cursor_style = 'BlinkingBar'
config.cursor_blink_rate = 750
config.cursor_blink_ease_in = 'Constant'
config.cursor_blink_ease_out = 'Constant'

---------------------------------------------------------------------------
-- Window
---------------------------------------------------------------------------
-- ~1 cell wide: matches the gap between tmux status pills. A cell is ~2x as
-- tall as wide, so 0.5cell top/bottom is about the same width; top is 0.625cell,
-- tuned by eye so the gap above the tmux status bar matches the left gap.
config.window_padding = { left = '1cell', right = '1cell', top = '0.625cell', bottom = '0.5cell' }
config.window_close_confirmation = 'NeverPrompt'

if is_mac then
  -- No title bar, still resizable, square corners (flag is nightly-only)
  config.window_decorations = 'RESIZE|MACOS_FORCE_SQUARE_CORNERS'
  -- Split the leftover width (window not a whole number of cells) evenly left
  -- and right (nightly-only). Vertical Top keeps the top gap exactly the padding;
  -- the leftover height goes to the bottom.
  config.window_content_alignment = { horizontal = 'Center', vertical = 'Top' }
  config.window_background_opacity = 0.8
  config.macos_window_background_blur = 20
  -- Both Option keys act as Alt/Meta (Alacritty: option_as_alt = "Both")
  config.send_composed_key_when_left_alt_is_pressed = false
  config.send_composed_key_when_right_alt_is_pressed = false
end

if is_windows then
  -- No title bar and no border: GlazeWM handles sizing.
  config.window_decorations = 'NONE'
  -- Transparent + Mica backdrop
  config.window_background_opacity = 0
  config.win32_system_backdrop = 'Mica'
  -- OpenGL: with WebGpu the background is opaque on Windows (wezterm #8148).
  -- Daisy-PC (NVIDIA) also needs NVIDIA Control Panel > Manage 3D Settings >
  -- wezterm-gui.exe > OpenGL GDI compatibility = Prefer compatible (wezterm #7594).
  config.front_end = 'OpenGL'
end

---------------------------------------------------------------------------
-- Windows: open into WSL (falls back to first distro, else Windows shell)
---------------------------------------------------------------------------
local PREFERRED_DISTRO = 'WSL:Ubuntu'

if is_windows then
  -- WSL domains start in the Linux home, not WezTerm's Windows folder
  local wsl_domains = wezterm.default_wsl_domains()
  for _, d in ipairs(wsl_domains) do
    d.default_cwd = '~'
  end
  config.wsl_domains = wsl_domains

  local wsl = wsl_domains[1] and wsl_domains[1].name or nil
  for _, d in ipairs(wsl_domains) do
    if d.name == PREFERRED_DISTRO then
      wsl = d.name
    end
  end
  if wsl then
    config.default_domain = wsl
  end
end

---------------------------------------------------------------------------
-- Keys. Ctrl+Space = tmux prefix (sends NUL), Ctrl+Shift+Space = WezTerm leader
---------------------------------------------------------------------------
config.leader = { key = 'Space', mods = 'CTRL|SHIFT', timeout_milliseconds = 1000 }

config.keys = {
  { key = 'Space', mods = 'CTRL', action = act.SendString '\x00' },
  -- Leader, x -> close current tab, no confirmation
  { key = 'x', mods = 'LEADER', action = act.CloseCurrentTab { confirm = false } },
}

if is_windows then
  -- PowerShell 7 if installed, else Windows PowerShell
  local PS = wezterm.run_child_process { 'where.exe', 'pwsh.exe' } and 'pwsh.exe' or 'powershell.exe'
  local LOCAL = { DomainName = 'local' } -- plain Windows, not WSL

  local windows_keys = {
    -- Leader, t -> new WSL tab
    { key = 't', mods = 'LEADER', action = act.SpawnTab 'DefaultDomain' },
    -- Leader, p -> PowerShell tab
    { key = 'p', mods = 'LEADER', action = act.SpawnCommandInNewTab { domain = LOCAL, args = { PS, '-NoLogo' } } },
    -- Leader, c -> cmd tab
    { key = 'c', mods = 'LEADER', action = act.SpawnCommandInNewTab { domain = LOCAL, args = { 'cmd.exe' } } },
    -- Leader, e -> elevated PowerShell in a separate admin WezTerm window
    {
      key = 'e',
      mods = 'LEADER',
      action = wezterm.action_callback(function()
        wezterm.background_child_process {
          'powershell.exe', '-NoProfile', '-Command',
          "Start-Process wezterm-gui.exe -Verb RunAs -ArgumentList '--config-file','"
            .. wezterm.config_file
            .. "','start','--domain','local','--','" .. PS .. "','-NoLogo'",
        }
      end),
    },
    -- Leader, l -> fuzzy launcher (shells + WSL distros)
    { key = 'l', mods = 'LEADER', action = act.ShowLauncherArgs { flags = 'FUZZY|LAUNCH_MENU_ITEMS|DOMAINS' } },
    -- Ctrl+C -> copy if WezTerm has a selection (then clear it), else send ^C.
    -- Rarely copies: mouse release already copies and clears, and tmux owns drags.
    {
      key = 'c',
      mods = 'CTRL',
      action = wezterm.action_callback(function(window, pane)
        if window:get_selection_text_for_pane(pane) ~= '' then
          window:perform_action(act.CopyTo 'Clipboard', pane)
          window:perform_action(act.ClearSelection, pane)
        else
          window:perform_action(act.SendKey { key = 'c', mods = 'CTRL' }, pane)
        end
      end),
    },
    -- Ctrl+V -> paste; Ctrl+Shift+V -> raw ^V (nvim visual block, tmux
    -- rectangle-toggle, zsh quoted-insert, Claude Code image paste)
    { key = 'v', mods = 'CTRL', action = act.PasteFrom 'Clipboard' },
    { key = 'V', mods = 'CTRL|SHIFT', action = act.SendKey { key = 'v', mods = 'CTRL' } },
  }
  for _, k in ipairs(windows_keys) do
    table.insert(config.keys, k)
  end

  config.launch_menu = {
    { label = 'PowerShell', args = { PS, '-NoLogo' }, domain = LOCAL },
    { label = 'PowerShell (Admin, sudo)', args = { PS, '-NoLogo', '-NoExit', '-Command', 'sudo ' .. PS .. ' -NoLogo' }, domain = LOCAL },
    { label = 'cmd', args = { 'cmd.exe' }, domain = LOCAL },
  }
end

---------------------------------------------------------------------------
-- Mouse: copy to clipboard on selection release, then clear the highlight
-- (WezTerm keeps a selection after copying. Claude Code is fullscreen and owns
-- its own mouse selection; tmux clears that one, see pane-set-clipboard)
---------------------------------------------------------------------------
config.mouse_bindings = {
  {
    event = { Up = { streak = 1, button = 'Left' } },
    mods = 'NONE',
    action = act.Multiple {
      act.CompleteSelectionOrOpenLinkAtMouseCursor 'ClipboardAndPrimarySelection',
      act.ClearSelection,
    },
  },
  {
    event = { Up = { streak = 2, button = 'Left' } },
    mods = 'NONE',
    action = act.Multiple {
      act.CompleteSelection 'ClipboardAndPrimarySelection',
      act.ClearSelection,
    },
  },
  {
    event = { Up = { streak = 3, button = 'Left' } },
    mods = 'NONE',
    action = act.Multiple {
      act.CompleteSelection 'ClipboardAndPrimarySelection',
      act.ClearSelection,
    },
  },
}

---------------------------------------------------------------------------
-- Theme: Kanagawa Dragon (inlined; built-in scheme is nightly-only)
---------------------------------------------------------------------------
config.colors = {
  foreground = '#c5c9c5',
  background = '#181616',

  cursor_bg = '#c5c9c5',
  cursor_fg = '#181616',
  cursor_border = '#c5c9c5',

  selection_bg = '#2d4f67',
  selection_fg = '#c8c093',

  ansi = {
    '#0d0c0c', -- black
    '#c4746e', -- red
    '#8a9a7b', -- green
    '#c4b28a', -- yellow
    '#8ba4b0', -- blue
    '#a292a3', -- magenta
    '#8ea4a2', -- cyan
    '#c8c093', -- white
  },
  brights = {
    '#a6a69c', -- black
    '#e46876', -- red
    '#87a987', -- green
    '#e6c384', -- yellow
    '#7fb4ca', -- blue
    '#938aa9', -- magenta
    '#7aa89f', -- cyan
    '#c5c9c5', -- white
  },
  indexed = {
    [16] = '#b6927b',
    [17] = '#b98d7b',
  },
}

return config
