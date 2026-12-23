-- File browser as a sidebar on the left, like an editor's explorer. Previews
-- and Neovim open to its right; opening a file in Neovim closes the sidebar.
-- In a tab that is just a shell at its prompt, the browser takes its place.
--
-- Not a block plugin: Rex already supplies both blocks, so init.lua requires this
-- file and calls setup(). The preview and edit keys act only in a file browser;
-- everywhere else they reach the pane as usual.
--
-- They are alt+shift keys on purpose. The browser gives no sign that its filter
-- or rename prompt is open, so plain p and enter would be taken from the prompt.

local BROWSER = "com.superlogical.fs.browser"
local VIEWER = "com.superlogical.viewer.file"
local SHELL = "com.superlogical.terminal.shell"
local PREVIEW = "Preview" -- label that marks the preview pane

local SIDEBAR_SHARE = 0.3 -- of the window's width

-- Calls report failure as nil and a message. Raise it, so one handler logs all.
local function must(result, err)
  if err then error(tostring(err), 0) end
  return result
end

local function call(creator, method, block_id, args)
  args = args or {}
  args.block_id = block_id
  return must(rex.block.call(creator, method, args))
end

local function node_id(node)
  return node.block_id or (node.split or node).split_id
end

-- Where the pane's program is working, or else what its shell last reported.
-- nil outside a terminal, and the browser then starts in the home folder.
local function folder_of(block_id, pwd_to_path)
  if not block_id then return nil end
  local args = { block_id = block_id }
  local ok, info = pcall(rex.block.call, "com.superlogical.terminal", "process", args)
  local cwd = ok and info and info.foreground and info.foreground.cwd
  if cwd and cwd ~= "" then return cwd end
  local read, result = pcall(rex.block.call, "com.superlogical.terminal", "pwd", args)
  return read and result and pwd_to_path(result.pwd) or nil
end

local SHELL_NAMES = { nu = true, pwsh = true, powershell = true, cmd = true,
  bash = true, zsh = true, fish = true, sh = true }

-- True for a shell with no program running in it. A command built into the
-- shell starts no process, so one that is still running also counts as idle.
local function is_idle_shell(block_id)
  local ok, info = pcall(rex.block.call, "com.superlogical.terminal", "process", { block_id = block_id })
  local child = ok and info and info.child
  local front = ok and info and info.foreground
  if not (child and front) or child.pid ~= front.pid then return false end
  return SHELL_NAMES[child.name:lower():gsub("%.exe$", "")] == true
end

-- Put a new pane where this one is, then close this one.
local function replace(block_id, spec)
  must(rex.session.new_split {
    anchor_id = block_id,
    direction = "horizontal",
    side = "after",
    focus = true,
    layout = rex.layout.block(spec),
  })
  call("block", "close", block_id)
end

-- The side-by-side split that has the block directly on its left.
local function split_right_of(node, block_id)
  if not node or node.block_id then return nil end
  local split = node.split or node
  if split.direction == "horizontal" and split.before.block_id == block_id then
    return split
  end
  return split_right_of(split.before, block_id) or split_right_of(split.after, block_id)
end

-- The window holding the block, and its preview pane if it has one.
local function look_around(block_id)
  local view = must(rex.session.view {})
  for _, window in ipairs(view.windows) do
    local mine, preview, layout = false, nil, nil
    for _, layer in ipairs(window.layers) do
      if layer.kind == "tiled" then layout = layer.layout end
      for _, b in ipairs(layer.blocks) do
        if b.block_id == block_id then mine = true end
        if b.flavor == VIEWER and b.label == PREVIEW then preview = b.block_id end
      end
    end
    if mine then return layout, preview end
  end
end

-- Add a pane to the right of the browser, taking half of what is there, so the
-- sidebar keeps its width.
local function split_beside(browser, layout, spec, focus)
  local args = {
    layout = rex.layout.block(spec),
    direction = "horizontal",
    focus = focus,
  }
  local split = split_right_of(layout, browser)
  if split then
    args.anchor_id = node_id(split.after)
    args.side = "before"
  else
    args.anchor_id = browser
    args.side = "after"
    args.ratio = SIDEBAR_SHARE -- the share of what comes first: the browser
  end
  must(rex.session.new_split(args))
end

-- Open the sidebar down the left of the current tab, or close the one there.
local function toggle(block_id, pwd_to_path)
  local view = must(rex.session.view {})
  local window
  for _, w in ipairs(view.windows) do
    if w.window_id == view.active_window_id then window = w end
  end
  if not window then return end

  local layout, open, count = nil, {}, 0
  for _, layer in ipairs(window.layers) do
    if layer.kind == "tiled" then layout = layer.layout end
    for _, b in ipairs(layer.blocks) do
      count = count + 1
      if b.flavor == BROWSER then open[#open + 1] = b.block_id end
    end
  end

  if #open > 0 then
    -- Closing the tab's only pane would close the tab, so a shell replaces it.
    if count == 1 then
      local ok, result = pcall(rex.block.call, "com.superlogical.terminal", "pwd", { block_id = open[1] })
      local dir = ok and result and pwd_to_path(result.pwd) or nil
      replace(open[1], { flavor = SHELL, options = dir and { cwd = dir } or nil })
    else
      for _, id in ipairs(open) do call("block", "close", id) end
    end
    return
  end
  if not layout then return end

  local dir = folder_of(block_id, pwd_to_path)
  local browser = { flavor = BROWSER, options = dir and { working_dir = dir } or nil }
  if count == 1 and layout.block_id and is_idle_shell(layout.block_id) then
    replace(layout.block_id, browser)
    return
  end

  must(rex.session.new_split {
    -- The whole layout, so the sidebar runs the full height of the tab.
    anchor_id = node_id(layout),
    direction = "horizontal",
    side = "before",
    ratio = SIDEBAR_SHARE,
    focus = true,
    layout = rex.layout.block(browser),
  })
end

local function selected(browser)
  local result = call("com.superlogical.fs", "selected", browser)
  local item = result and result.items and result.items[1]
  if not item or item.kind == "other" then return nil end
  item.is_folder = item.kind == "directory" or item.mime == "inode/directory"
  return item
end

local function preview(browser)
  local item = selected(browser)
  if not item then return end

  local layout, pane = look_around(browser)
  if pane then
    call("com.superlogical.viewer", "open", pane, {
      items = rex.json.array {
        { kind = item.is_folder and "directory" or "file", path = item.path, name = item.name },
      },
      index = 0,
    })
    must(rex.session.focus_block { block_id = pane })
    return
  end

  split_beside(browser, layout,
    { flavor = VIEWER, label = PREVIEW, options = { path = item.path } }, true)
end

local function edit(browser)
  local item = selected(browser)
  if not item or item.is_folder then return end

  local spec = {
    flavor = SHELL,
    label = item.name,
    options = { command = { "nvim", item.path }, cwd = item.path:match("^(.*)[/\\]") },
  }

  local layout, pane = look_around(browser)
  if pane then
    -- Split the preview, then close it: Neovim ends up exactly where it was.
    must(rex.session.new_split {
      anchor_id = pane,
      direction = "horizontal",
      side = "after",
      focus = true,
      layout = rex.layout.block(spec),
    })
    call("block", "close", pane)
  else
    split_beside(browser, layout, spec, true)
  end

  -- The file is picked, so the sidebar goes. Last, once Neovim has its place.
  call("block", "close", browser)
end

-- The browser a key press is about: the pane itself, or, when the preview may
-- answer too, the one beside the preview. nil in any other pane.
local function browser_for(block_id, from_preview)
  local blocks = must(rex.session.list_blocks {}).blocks
  local here
  for _, b in ipairs(blocks) do
    if b.block_id == block_id then here = b end
  end
  if not here then return nil end
  if here.flavor == BROWSER then return block_id end
  if not (from_preview and here.flavor == VIEWER and here.label == PREVIEW) then return nil end
  for _, b in ipairs(blocks) do
    if b.flavor == BROWSER and b.window_id == here.window_id then return b.block_id end
  end
end

-- A key function that takes the key (true) only where it has a browser to act
-- on. An error before that point passes the key on, so it is never lost.
local function in_browser(name, run, from_preview)
  return function(ctx)
    local ok, browser = pcall(browser_for, ctx.block_id, from_preview)
    if not ok then rex.log("files: " .. name .. ": " .. tostring(browser)) end
    if not ok or not browser then return false end

    local done, err = pcall(run, browser)
    if not done then rex.log("files: " .. name .. ": " .. tostring(err)) end
    return true
  end
end

local M = {}

---@param opts { key: string, preview_key: string, edit_key: string, pwd_to_path: fun(pwd?: string): string? }
function M.setup(opts)
  rex.action {
    name = "files_open",
    title = "Toggle File Browser",
    run = function(ctx)
      local ok, err = pcall(toggle, ctx.block_id, opts.pwd_to_path)
      if not ok then rex.log("files: toggle: " .. tostring(err)) end
    end,
  }

  rex.bind(opts.key, "files_open")
  rex.bind(opts.preview_key, in_browser("preview", preview))
  rex.bind(opts.edit_key, in_browser("edit", edit, true))
end

return M
