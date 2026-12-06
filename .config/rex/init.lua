-- Rex config. Tabs, splits, panes and sessions use Rex's default keys.

-- ctrl+x starts a sequence, so ctrl+x twice sends it through to the program
rex.bind("ctrl+x>ctrl+x", "pane.send_key", { key = "ctrl+x" })

-- Vim-style pane navigation
rex.bind("ctrl+x>h", "pane.focus", { direction = "left" })
rex.bind("ctrl+x>j", "pane.focus", { direction = "down" })
rex.bind("ctrl+x>k", "pane.focus", { direction = "up" })
rex.bind("ctrl+x>l", "pane.focus", { direction = "right" })

-- Lazygit in a floating pane over 90% of the window, in the pane's directory
rex.action{
  name = "lazygit_popup",
  title = "Lazygit Popup",
  run = function(ctx)
    local cwd
    local proc = rex.block.call("com.superlogical.terminal", "process")
    if proc then
      cwd = (proc.foreground and proc.foreground.cwd) or (proc.child and proc.child.cwd)
    end
    rex.session.new_layer{
      bounds = { 0.05, 0.05, 0.9, 0.9 },
      focus = true,
      layout = rex.layout.block{
        flavor = "com.superlogical.terminal.shell",
        label = "lazygit",
        options = { command = { "lazygit" }, cwd = cwd },
      },
    }
  end,
}
rex.bind("ctrl+x>shift+g", "lazygit_popup")

-- Appearance from ~/.config/ghostty/config: run "Apply Appearance" from the
-- command palette (shift+cmd+p) once on a new machine
rex.action{
  name = "apply_appearance",
  title = "Apply Appearance",
  run = function(ctx)
    -- Frappé becomes the dark theme and Latte the light one
    local themes = os.getenv("HOME") .. "/.config/rex/themes/"
    rex.client.queue("client.theme.import", { path = themes .. "catppuccin-frappe" })
    rex.client.queue("client.theme.import", { path = themes .. "catppuccin-latte" })
    rex.client.queue("client.setting.terminal.typography.font", { value = "MesloLGMDZ Nerd Font Mono" })
    rex.client.queue("client.setting.terminal.typography.size", { value = 16 })
    rex.client.queue("client.setting.terminal.cursor.style", { value = "block" })
    -- Nothing transparent: opaque windows (classic instead of glass) and no
    -- fading of inactive panes, so the terminal reads well over other windows.
    -- The active pane is marked by a highlighted edge instead.
    rex.client.queue("client.setting.interface.appearance.style", { value = "classic" })
    rex.client.queue("client.setting.interface.inactive_panes.content_opacity", { value = 100 })
    rex.client.queue("client.setting.interface.inactive_panes.surface_opacity", { value = 100 })
    rex.client.queue("client.setting.interface.active_panes.active_border", { value = true })
    rex.client.queue("client.setting.interface.active_panes.active_border_color", { value = "accent" })
    rex.client.queue("client.setting.interface.active_panes.active_border_opacity", { value = 80 })
  end,
}
