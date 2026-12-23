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


-- Panes
-- Panes-only picker for the current session, like WezTerm's PaneSelect. The
-- built-in pane.go_to ("Go to Anything…") lists every session and process, and
-- on the Mac it needs the experimental New Quick Switcher.
local TERMINAL = "com.superlogical.terminal"

-- A terminal reports its folder as a file:// URL (OSC 7) or a plain path.
local function pwd_to_path(pwd)
  if not pwd then return nil end
  local path = pwd:gsub("^file://[^/]*", ""):gsub("%%(%x%x)", function(hex)
    return string.char(tonumber(hex, 16))
  end)
  return path
end

rex.action {
  name  = "pick_pane",
  title = "Switch Pane…",
  run   = function(ctx, args)
    local listed, err = rex.session.list_blocks {}
    if not listed then
      print("pick_pane: list_blocks failed: " .. tostring(err))
      return
    end

    -- Tab number of each window, so rows can say which tab a pane is in.
    local tab_of = {}
    local view = rex.session.view {}
    if view then
      for i, w in ipairs(view.windows) do tab_of[w.window_id] = i end
    end

    local items = {}
    for _, b in ipairs(listed.blocks) do
      if b.placement == "placed" and b.creator_name == TERMINAL and b.block_id ~= ctx.block_id then
        local title, pwd
        -- rex.block(...) handles aren't callable on every Rex version (the Mac
        -- server's rex.block isn't a function), so use rex.block.call with an
        -- explicit block_id. One pane failing to answer shouldn't drop the list.
        local ok_t, t = pcall(rex.block.call, TERMINAL, "title", { block_id = b.block_id })
        local ok_p, p = pcall(rex.block.call, TERMINAL, "pwd", { block_id = b.block_id })
        title = ok_t and t and t.title or nil
        pwd = ok_p and p and p.pwd or nil
        if title == nil or title == "" then title = b.label end
        items[#items + 1] = {
          id       = b.block_id,
          title    = title,
          subtitle = pwd_to_path(pwd),
          detail   = tab_of[b.window_id] and ("tab " .. tab_of[b.window_id]) or nil,
          icon     = "terminal",
        }
      end
    end

    if #items == 0 then
      print("pick_pane: no other panes in this session")
      return
    end

    local id, why = rex.ui.pick {
      title       = "Switch pane",
      placeholder = "Filter panes",
      items       = items,
    }
    if id == nil then
      if why ~= "cancelled" then print("pick_pane: " .. tostring(why)) end
      return
    end

    local _, ferr = rex.session.focus_block { block_id = id }
    if ferr then print("pick_pane: focus_block failed: " .. tostring(ferr)) end
  end,
}

rex.bind(mod .. "+shift+g", "pick_pane")
rex.bind(mod .. "+shift+d", "pane.go_to_directory")

-- File browser: alt+shift+f toggles a sidebar in this pane's folder. In it,
-- alt+shift+p previews the selected file; alt+shift+e opens it in Neovim and closes the sidebar.
require("plugins.files").setup {
  key         = "alt+shift+f",
  preview_key = "alt+shift+p",
  edit_key    = "alt+shift+e",
  pwd_to_path = pwd_to_path,
}

-- Pane labels: a big letter over each pane of this tab; press it to jump.
-- The block lives in plugins/pane_labels/init.lua. Needs server 1.1.0-preview.2 or later.
rex.plugin { name = "pane_labels", module = "plugins.pane_labels" }

-- Walk a window's tiled layout and collect each pane's rect, in layout order.
local function collect(node, panes)
  if not node then return end
  if node.block_id then
    panes[#panes + 1] = { id = node.block_id, rect = node.rect }
    return
  end
  local split = node.split or node
  collect(split.before, panes)
  collect(split.after, panes)
end

rex.action {
  name  = "pane_labels",
  title = "Pane Labels",
  run   = function(ctx)
    local view, verr = rex.session.view {}
    if not view then
      rex.log("pane_labels: view failed: " .. tostring(verr))
      return
    end

    local window
    for _, w in ipairs(view.windows) do
      if w.window_id == view.active_window_id then window = w end
    end
    if not window then return end

    -- A second press closes the labels.
    local was_open = false
    for _, layer in ipairs(window.layers) do
      for _, b in ipairs(layer.blocks) do
        if b.flavor == "local.pane.label" then
          rex.session.close_layer { layer_id = layer.layer_id }
          was_open = true
        end
      end
    end
    if was_open then return end

    local panes = {}
    for _, layer in ipairs(window.layers) do
      if layer.kind == "tiled" then
        collect(layer.layout, panes)
      end
    end
    if #panes < 2 then return end
    while #panes > 9 do panes[#panes] = nil end

    local targets = {}
    for i, pane in ipairs(panes) do targets[i] = pane.id end

    local keys = { "a", "s", "d", "f", "g", "h", "j", "k", "l" }

    for i, pane in ipairs(panes) do
      -- Bounds are fractions of the window, so convert cells using this pane's
      -- own size: it covers rect[3] of the window's width in `columns` cells.
      local read, size = pcall(rex.block.call, "com.superlogical.terminal", "size", { block_id = pane.id })
      local columns = read and size and size.columns or 80
      local rows    = read and size and size.rows or 24
      local rect = pane.rect
      -- A 5x5 letter with a margin is 9x7 cells. The extra is the app's padding.
      local w = math.min(rect[3], 11.2 * rect[3] / columns)
      local h = math.min(rect[4], 7.6 * rect[4] / rows)

      local _, err = rex.session.new_layer {
        bounds = { rect[1] + (rect[3] - w) / 2, rect[2] + (rect[4] - h) / 2, w, h },
        focus  = i == #panes,
        layout = rex.layout.block {
          flavor  = "local.pane.label",
          options = { key = keys[i], targets = rex.json.array(targets), from = window.focused_block_id },
        },
      }
      if err then rex.log("pane_labels: new_layer failed: " .. tostring(err)) end
    end
  end,
}

rex.bind("alt+shift+s", "pane_labels")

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

-- Managed by `leaf rex install`; `leaf rex uninstall` removes it.
-- This file is shared between Windows and the Mac, so each platform keeps its own
-- install here. Re-running `leaf rex install` rewrites this whole block with the
-- current machine's paths only: put the other platform's branch back afterwards.
if is_windows then
  dofile("C:\\Users\\bwilliams\\.config\\rex\\plugins\\leaf\\init.lua").setup({ bin = { "C:\\Users\\bwilliams\\AppData\\Local\\Programs\\leaf\\leaf.exe" } })
else
  dofile("/Users/bwilliams/.config/rex/plugins/leaf/init.lua").setup({ bin = { "/opt/homebrew/bin/leaf" } })
end
