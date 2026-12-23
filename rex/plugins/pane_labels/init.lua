-- Pane labels: one small floating block over the middle of each pane, showing
-- its key. The real panes stay visible, so there is nothing to line up.
-- The pane_labels action passes every pane to every label, so whichever label
-- has keyboard focus can jump anywhere.

local KEYS = { "a", "s", "d", "f", "g", "h", "j", "k", "l" }
local FLAVOR = "local.pane.label"

-- 5x5 letters: a plugin can't change the font size, so it draws big ones.
local GLYPHS = {
  a = { " ███ ", "█   █", "█████", "█   █", "█   █" },
  s = { " ████", "█    ", " ███ ", "    █", "████ " },
  d = { "████ ", "█   █", "█   █", "█   █", "████ " },
  f = { "█████", "█    ", "████ ", "█    ", "█    " },
  g = { " ████", "█    ", "█  ██", "█   █", " ████" },
  h = { "█   █", "█   █", "█████", "█   █", "█   █" },
  j = { "█████", "   █ ", "   █ ", "█  █ ", " ██  " },
  k = { "█   █", "█  █ ", "███  ", "█  █ ", "█   █" },
  l = { "█    ", "█    ", "█    ", "█    ", "█████" },
}

local function draw(self, frame)
  local style = rex.tui.style { bold = true, reverse = true }
  frame:fill(style)

  local key = self.options.key or "?"
  local glyph = GLYPHS[key]
  if not glyph or frame.width < 5 or frame.height < 5 then
    glyph = { key }  -- too small for the big letter
  end

  local column = 1 + math.floor((frame.width - rex.text.width(glyph[1])) / 2)
  local top = 1 + math.floor((frame.height - #glyph) / 2)
  for i, line in ipairs(glyph) do
    frame:print(column, top + i - 1, style(line))
  end
end

-- Focus the target, then close the other labels, and this one last: nothing
-- after self:close() should depend on this block.
local function finish(self, id)
  if id then
    local _, err = rex.session.focus_block { block_id = id }
    if err then rex.log("pane_labels: focus_block failed: " .. tostring(err)) end
  end

  local view = rex.session.view {}
  for _, window in ipairs(view and view.windows or {}) do
    for _, layer in ipairs(window.layers) do
      for _, b in ipairs(layer.blocks) do
        if b.flavor == FLAVOR and b.block_id ~= self.id then
          rex.session.close_layer { layer_id = layer.layer_id }
        end
      end
    end
  end

  self:close()
end

local keys = {
  escape = function(self) finish(self, self.options.from) end,
}
for i, key in ipairs(KEYS) do
  keys[key] = function(self)
    local id = (self.options.targets or {})[i]
    if id then finish(self, id) end
  end
end

rex.block_type {
  name = FLAVOR,
  title = "Pane Label",
  draw = draw,
  keys = keys,
}

-- Close the labels when focus leaves them, such as after a click on a pane.
-- A window counts only once a label has had focus: while the labels are still
-- opening, a real pane has it.
local armed = {}

rex.on("session_view_changed", function(event, ctx)
  local session = (event and event.session_id) or (ctx and ctx.session_id)
  local view = rex.session.view { session_id = session }
  if not view then return end

  for _, window in ipairs(view.windows) do
    local layers, on_label = {}, false
    for _, layer in ipairs(window.layers) do
      for _, b in ipairs(layer.blocks) do
        if b.flavor == FLAVOR then
          layers[#layers + 1] = layer.layer_id
          if b.block_id == window.focused_block_id then on_label = true end
        end
      end
    end

    if #layers == 0 then
      armed[window.window_id] = nil
    elseif on_label and window.window_id == view.active_window_id then
      armed[window.window_id] = true
    elseif armed[window.window_id] then
      armed[window.window_id] = nil
      for _, id in ipairs(layers) do
        rex.session.close_layer { session_id = session, layer_id = id }
      end
    end
  end
end)
