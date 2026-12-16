-- Rex config, migrated from WezTerm (~/.config/wezterm/keys.lua).
-- WezTerm's modifier on Windows is SHIFT|CTRL; keys are written unshifted (US layout).

local is_windows = package.config:sub(1,1) == "\\"

-- Scrollback
rex.bind("ctrl+shift+k", "client.scroll.pages", { count = -0.5 })
rex.bind("ctrl+shift+j", "client.scroll.pages", { count = 0.5 })

-- Tabs
rex.bind("ctrl+shift+t", "client.tab.new")
rex.bind("ctrl+shift+l", "client.tab.next")
rex.bind("ctrl+shift+h", "client.tab.previous")
rex.bind("ctrl+shift+.", "client.tab.move.forward")  -- ">"
rex.bind("ctrl+shift+,", "client.tab.move.backward") -- "<"
rex.bind("ctrl+shift+b", "pane.move_to_new_tab")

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
