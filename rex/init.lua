-- Rex config, migrated from WezTerm (~/.config/wezterm/keys.lua).
-- WezTerm's modifier on Windows is SHIFT|CTRL; keys are written unshifted (US layout).

-- Moves the app to the tab `step` away within the current session, wrapping.
-- The app's own client.tab.next/previous cross into other sessions in sidebar
-- view, and session.focus_*_window changes only the server's active window,
-- which the app doesn't follow. client.tab.goto counts tabs in the current
-- session only while the app's tabs.goto_current_session setting is on.
local function goto_session_tab(ctx, step)
  local view, err = rex.session.view {}
  if not view then
    print("goto_session_tab: session.view failed: " .. tostring(err))
    return
  end

  local current = view.active_window_id
  if ctx.block_id then
    local described, derr = rex.session.describe_block { block_id = ctx.block_id }
    if described then
      current = described.block.window_id
    else
      print("goto_session_tab: describe_block failed: " .. tostring(derr))
    end
  end

  local n = #view.windows
  for i, w in ipairs(view.windows) do
    if w.window_id == current then
      rex.client.queue("client.tab.goto", { index = (i - 1 + step) % n + 1 })
      return
    end
  end
  print("goto_session_tab: current tab not found: " .. tostring(current))
end

rex.action {
  name  = "prev_session_tab",
  title = "Goto Previous Tab",
  run   = function(ctx, args) goto_session_tab(ctx, -1) end,
}

rex.action {
  name  = "next_session_tab",
  title = "Goto Next Tab",
  run   = function(ctx, args) goto_session_tab(ctx, 1) end,
}

-- Scrollback
rex.bind("ctrl+shift+k", "client.scroll.pages", { count = -0.5 })
rex.bind("ctrl+shift+j", "client.scroll.pages", { count = 0.5 })

-- Tabs
rex.bind("ctrl+shift+t", "client.tab.new")
rex.bind("ctrl+shift+l", "next_session_tab")
rex.bind("ctrl+shift+h", "prev_session_tab")
rex.bind("ctrl+shift+.", "client.tab.move.forward")  -- ">"
rex.bind("ctrl+shift+,", "client.tab.move.backward") -- "<"

-- Session
rex.bind("ctrl+shift+n", "session.new");
rex.bind("ctrl+shift+r", "session.rename");
rex.bind("ctrl+shift+s", "session.switch");
rex.bind("ctrl+shift+[", "session.previous");
rex.bind("ctrl+shift+]", "session.next");


-- Splits
rex.bind("ctrl+shift+enter", "pane.split.auto")                     -- smart_split
rex.bind("ctrl+shift+\\", "pane.split", { direction = "right" })    -- "|"
rex.bind("ctrl+shift+-", "pane.split", { direction = "down" })      -- "_"
rex.bind("ctrl+shift+m", "pane.zoom")

-- Font size
rex.bind("ctrl+shift+9", "client.font.decrease") -- "("
rex.bind("ctrl+shift+0", "client.font.increase") -- ")"

-- Clipboard, copy mode, search
rex.bind("ctrl+shift+c", "pane.copy")
rex.bind("ctrl+shift+v", "pane.paste")
rex.bind("ctrl+shift+x", "pane.copy_mode.enter")
rex.bind("ctrl+shift+f", "client.find.open")

-- Command palette
rex.bind("ctrl+shift+p", "client.palette.toggle")
