---@meta
-- Hand-written LuaLS types for the parts of the Rex Lua API this config uses.
-- Checked against Rex server 1.1.0-preview.3. The block and plugin API has no
-- published reference, so those types describe what was observed. Add to this
-- file as the config starts using more. Never required at run time.

-- Layout and session ---------------------------------------------------------

---@class rex.BlockInfo
---@field block_id string
---@field label string
---@field flavor? string
---@field creator_name? string

---@class rex.ListedBlock : rex.BlockInfo
---@field placement "placed"|"detached"
---@field window_id? string
---@field layer_id? string

---A node of a window's tiled layout: a pane, or a split of two nodes.
---@class rex.LayoutNode
---@field rect number[] x, y, width and height as fractions of the window
---@field block_id? string set on a pane
---@field split? rex.Split set on a split

---@class rex.Split
---@field split_id string
---@field direction "horizontal"|"vertical"
---@field ratio number
---@field before rex.LayoutNode
---@field after rex.LayoutNode

---@class rex.Layer
---@field layer_id string
---@field kind string "tiled" for the layout; anything else floats
---@field bounds number[]
---@field layout? rex.LayoutNode
---@field blocks rex.BlockInfo[]

---@class rex.Window
---@field window_id string
---@field label string
---@field focused_block_id? string
---@field layers rex.Layer[]

---@class rex.SessionView
---@field session_id string
---@field label string
---@field revision integer
---@field active_window_id? string
---@field windows rex.Window[]

---@class rex.BlockSpec
---@field flavor string such as "com.superlogical.terminal.shell"
---@field options? table
---@field label? string

---@class rex.LayoutSpec
---@field block? rex.BlockSpec
---@field split? table

-- Calls return nil and a message when they fail.
---@class rex.SessionAPI
local session = {}

---@param args { layout: rex.LayoutSpec, label?: string, focus?: boolean, session_id?: string }
---@return table? result, string? err
function session.new_window(args) end

---@param args { anchor_id: string, layout: rex.LayoutSpec, direction: "horizontal"|"vertical", side?: "before"|"after", focus?: boolean, session_id?: string }
---@return table? result, string? err
function session.new_split(args) end

---@param args { direction: "left"|"right"|"up"|"down", wrap?: boolean, session_id?: string }
---@return table? result, string? err
function session.focus_direction(args) end

---@param args? { session_id?: string }
---@return rex.SessionView? view, string? err
function session.view(args) end

---@param args? { session_id?: string }
---@return { blocks: rex.ListedBlock[] }? listed, string? err
function session.list_blocks(args) end

---@param args { block_id: string, session_id?: string }
---@return table? result, string? err
function session.focus_block(args) end

---@param args { layout: rex.LayoutSpec, bounds: number[], focus?: boolean, window_id?: string, session_id?: string }
---@return { block_ids: string[], layer_id: string }? result, string? err
function session.new_layer(args) end

---@param args { layer_id: string, session_id?: string }
---@return table? result, string? err
function session.close_layer(args) end

---@class rex.BlockAPI
---@overload fun(...): any
local block = {}

---Calls a method on a block, such as "title", "pwd" or "size" of
---"com.superlogical.terminal".
---@param creator string
---@param method string
---@param args { block_id: string, [string]: any }
---@return table? result, string? err
function block.call(creator, method, args) end

---@class rex.LayoutAPI
local layout = {}

---@param spec rex.BlockSpec
---@return rex.LayoutSpec
function layout.block(spec) end

-- Prompts, text and JSON -----------------------------------------------------

---@class rex.PickItem
---@field id string
---@field title string
---@field subtitle? string
---@field detail? string
---@field icon? string
---@field selected? boolean

---@class rex.UI
local ui = {}

---@param spec { title: string, items: rex.PickItem[], placeholder?: string, multiple?: boolean, allow_other?: boolean }
---@return string? id, string? why
function ui.pick(spec) end

---@param spec { title: string, placeholder?: string, value?: string }
---@return string? text, string? why
function ui.input(spec) end

---@class rex.Text
local text = {}

---Width in terminal cells.
---@param s string
---@return integer
function text.width(s) end

---@param s string
---@param width integer cells
---@return string
function text.truncate(s, width) end

---@class rex.Json
local json = {}

---Keeps an empty list a list when encoded.
---@param t? table
---@return table
function json.array(t) end

---@param value any
---@return string
function json.encode(value) end

---@param s string
---@return any
function json.decode(s) end

-- Programs, the app, files and timers ----------------------------------------

---@class rex.ExecOptions
---@field env? table<string, string>
---@field timeout? number seconds
---@field detach? boolean

---@class rex.ExecResult
---@field ok boolean
---@field stdout? string
---@field stderr? string

---Call it to run a program and wait; `rex.exec.start` doesn't wait.
---@class rex.ExecAPI
---@overload fun(argv: string[], opts?: rex.ExecOptions): rex.ExecResult?
local exec = {}

---@param argv string[]
---@param opts? rex.ExecOptions
---@return table? handle, string? err
function exec.start(argv, opts) end

---@class rex.ClientAPI
local client = {}

---Asks the app to run one of its actions after this action returns.
---@param action string
---@param args? table
function client.queue(action, args) end

---Asks the app to run one of its actions now, and waits for the answer.
---@param args { action: string, args?: table, client_id?: string }
---@return table? result, string? err
function client.perform(args) end

---@class rex.FS
local fs = {}

---@param path string
---@return boolean
function fs.exists(path) end

---@param path string
---@return string? content, string? err
function fs.read(path) end

---@param path string
---@param content string
---@return any ok, string? err
function fs.write(path, content) end

---@class rex.Timer
local timer = {}

function timer:cancel() end

---@return boolean
function timer:active() end

-- Blocks and drawing (plugin files only) -------------------------------------

---@class rex.StyleSpec
---@field bold? boolean
---@field dim? boolean
---@field reverse? boolean
---@field fg? string
---@field bg? string

---Call a style with text to draw that text in it.
---@class rex.Style
---@overload fun(text: string): any

---@class rex.TUI
local tui = {}

---@param spec rex.StyleSpec
---@return rex.Style
function tui.style(spec) end

---What a block draws on. Columns and rows count from 1.
---@class rex.Frame
---@field width integer
---@field height integer
local frame = {}

---@param column integer
---@param row integer
---@param text any a string, or a style called with a string
function frame:print(column, row, text) end

---@param style rex.Style
function frame:fill(style) end

---The block instance passed to draw and key handlers.
---@class rex.Self
---@field id string the block's ID
---@field options table what the layout passed in `options`
---@field state table kept across plugin restarts
local instance = {}

function instance:close() end

---@class rex.BlockType
---@field name string creator and flavor, such as "local.pane.label"
---@field title string
---@field draw? fun(self: rex.Self, frame: rex.Frame)
---@field keys? table<string, fun(self: rex.Self)>

-- The rex global --------------------------------------------------------------

---@class rex.ActionContext
---@field session_id? string
---@field block_id? string
---@field client_id? string
---@field origin? string such as "key", "palette" or "cli"
---@field server? string set for a session on another host

---@class rex.Action
---@field name string
---@field title string
---@field run fun(ctx: rex.ActionContext, args: table)
---@field description? string
---@field category? string
---@field keywords? string
---@field args? table<string, string>

---@class Rex
---@field session rex.SessionAPI
---@field block rex.BlockAPI
---@field layout rex.LayoutAPI
---@field ui rex.UI
---@field text rex.Text
---@field json rex.Json
---@field tui rex.TUI
---@field exec rex.ExecAPI
---@field client rex.ClientAPI
---@field fs rex.FS
---Used by plugins/leaf, left untyped:
---@field match any
rex = {}

---Removes a binding.
---@param key string
function rex.unbind(key) end

---Runs an action and returns what it returned.
---@param name string
---@param args? table
---@return any result, string? err
function rex.invoke(name, args) end

---@param seconds number
function rex.sleep(seconds) end

---@param seconds number
---@param fn fun(ctx?: rex.ActionContext)
---@return rex.Timer
function rex.after(seconds, fn) end

---@param seconds number
---@param fn fun(ctx?: rex.ActionContext)
---@return rex.Timer
function rex.every(seconds, fn) end

---@param key string such as "ctrl+shift+t"
---@param action string|fun(ctx: rex.ActionContext): boolean? an action's name, or a function; true takes the key, false passes it to the pane
---@param args? table
function rex.bind(key, action, args) end

---@param spec rex.Action
function rex.action(spec) end

---Declares a plugin in init.lua. Give `module` for Lua or `command` for a program.
---@param spec { name: string, module?: string, command?: string[], env?: table<string, string>, settings?: table }
function rex.plugin(spec) end

---Declares a block. Only works in a plugin's files.
---@param spec rex.BlockType
function rex.block_type(spec) end

---@param event string such as "session_view_changed"
---@param handler fun(event: table, ctx?: rex.ActionContext)
function rex.on(event, handler) end

---@param key string
---@param value any
function rex.set(key, value) end

---@param ... any
function rex.log(...) end
