-- Rex config, migrated from WezTerm (~/.config/wezterm/keys.lua).
-- WezTerm's modifier on Windows is SHIFT|CTRL; keys are written unshifted (US layout).

local is_windows = package.config:sub(1,1) == "\\"

local mod = is_windows and "ctrl" or "cmd"

-- Scrollback
rex.bind(mod .. "+shift+k", "client.scroll.pages", { count = -0.5 })
rex.bind(mod .. "+shift+j", "client.scroll.pages", { count = 0.5 })

-- Tabs
rex.bind(mod .. "+shift+t", "client.tab.new")
rex.bind(mod .. "+shift+l", "client.tab.next")
rex.bind(mod .. "+shift+h", "client.tab.previous")
rex.bind(mod .. "+shift+.", "client.tab.move.forward")  -- ">"
rex.bind(mod .. "+shift+,", "client.tab.move.backward") -- "<"
rex.bind(mod .. "+shift+b", "pane.move_to_new_tab")

-- Session
rex.bind(mod .. "+shift+n", "session.new")
rex.bind(mod .. "+shift+r", "session.rename")
rex.bind(mod .. "+shift+s", "session.switch")
rex.bind(mod .. "+shift+[", "session.previous")
rex.bind(mod .. "+shift+]", "session.next")


-- Splits
rex.bind(mod .. "+shift+enter", "pane.split.auto")                     -- smart_split
rex.bind(mod .. "+shift+\\", "pane.split", { direction = "right" })    -- "|"
rex.bind(mod .. "+shift+-", "pane.split", { direction = "down" })      -- "_"
rex.bind(mod .. "+shift+m", "pane.zoom")

-- Font size
rex.bind(mod .. "+shift+9", "client.font.decrease") -- "("
rex.bind(mod .. "+shift+0", "client.font.increase") -- ")"

-- Clipboard, copy mode, search
rex.bind(mod .. "+shift+c", "pane.copy")
rex.bind(mod .. "+shift+v", "pane.paste")
rex.bind(mod .. "+shift+x", "pane.copy_mode.enter")
rex.bind(mod .. "+shift+f", "client.find.open")

-- Command palette
rex.bind(mod .. "+shift+p", "client.palette.toggle")

-- >>> leaf >>>
-- Managed by `leaf rex install`; `leaf rex uninstall` removes it.
-- plugin: f20f6874e5632524
dofile("/Users/bwilliams/.config/rex/plugins/leaf/init.lua").setup({ bin = { "/opt/homebrew/bin/leaf" } })
-- open: document classic extensions:fd19da63781f056d
-- <<< leaf <<<
