-- Rex config. Tabs, splits, panes and sessions use Rex's default keys.

-- ctrl+x starts a sequence, so ctrl+x twice sends it through to the program
rex.bind("ctrl+x>ctrl+x", "pane.send_key", { key = "ctrl+x" })

-- Vim-style pane navigation
rex.bind("cmd+h", "pane.focus", { direction = "left" })
rex.bind("cmd+j", "pane.focus", { direction = "down" })
rex.bind("cmd+k", "pane.focus", { direction = "up" })
rex.bind("cmd+l", "pane.focus", { direction = "right" })

-- Tabs left and right, sessions down and up the sidebar
rex.bind("cmd+shift+h", "client.tab.previous")
rex.bind("cmd+shift+l", "client.tab.next")
rex.bind("cmd+shift+j", "session.next")
rex.bind("cmd+shift+k", "session.previous")

-- List sessions to switch between
rex.bind("cmd+s", "session.switch")

-- Older ctrl+x versions of the pane navigation, kept while switching to cmd+hjkl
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
rex.bind("cmd+shift+g", "lazygit_popup")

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
    -- Nothing transparent: inactive panes are not faded (opacity is 0 to 1),
    -- so the terminal reads well over other windows. The active pane is
    -- marked by a full-strength highlighted edge instead. A direct value did
    -- not stick for the edge's opacity, so it is raised by slider steps.
    rex.client.queue("client.setting.interface.inactive_panes.content_opacity", { value = 1 })
    rex.client.queue("client.setting.interface.inactive_panes.surface_opacity", { value = 1 })
    rex.client.queue("client.setting.interface.active_panes.active_border", { value = true })
    rex.client.queue("client.setting.interface.active_panes.active_border_color", { value = "accent" })
    rex.client.queue("client.setting.interface.active_panes.active_border_opacity", { increase = 50 })
  end,
}
