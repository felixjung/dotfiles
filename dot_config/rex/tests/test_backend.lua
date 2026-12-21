-- Runs in clean headless Neovim with the installed, locked smart-splits copy.
vim.opt.rtp:prepend(vim.fn.getcwd() .. "/../nvim")
vim.opt.rtp:prepend(vim.fn.stdpath("data") .. "/lazy/smart-splits.nvim")
local backend = require("config.rex_backend")
local spec = dofile("../nvim/lua/plugins/editor.lua")[1]
vim.env.REX_SESSION, vim.env.REX_BLOCK = nil, nil
assert(not backend.detect())
vim.env.REX_SESSION = "session:test"
assert(not backend.detect(), "A session alone cannot identify the source pane")
vim.env.REX_SESSION = nil
local original = { mux = { backend = "existing" } }
spec.opts(nil, original)
assert(original.mux.backend == "existing")
-- Current Rex terminals provide only REX_BLOCK; it also resolves the session.
vim.env.REX_SESSION, vim.env.REX_BLOCK = nil, "block:test"
assert(backend.detect(), "Rex must be detected without the retired REX_SESSION")
vim.env.REX_SERVER, vim.env.REX_BIN_PATH = "unix:///remote/socket", "/custom folder/rex"
assert(backend.detect())
local opts = {}
spec.opts(nil, opts)
assert(opts.mux.backend == "config.rex_backend")
local sent, fail, has_divider = {}, false, true
local expected_session = "block:test"
vim.system = function(argv, options)
  assert(options.timeout == 1500)
  assert(argv[1] == "/custom folder/rex")
  local offset = argv[5] == "smart_splits_resize" and 1 or 0
  local side_only = argv[8] == "side_only=true"
  if side_only then
    offset = offset + 1
  end
  assert(argv[7 + offset] == "-s" and argv[8 + offset] == expected_session)
  assert(argv[9 + offset] == "-b" and argv[10 + offset] == "block:test")
  assert(vim.env.REX_SERVER == "unix:///remote/socket")
  local request = offset > 0 and (argv[6] .. "/" .. argv[7]) or argv[6]
  sent[#sent + 1] = side_only and (request .. "/side_only=true") or request
  if fail then
    error("missing CLI")
  end
  return {
    wait = function()
      return { code = 0, stdout = vim.json.encode({ handled = has_divider or not side_only }) }
    end,
  }
end
vim.notify_once = function() end
local splits = require("smart-splits")
splits.setup(opts)
assert(require("smart-splits.backend").resolve().name == "Rex")
vim.cmd("vsplit")
local left = vim.api.nvim_get_current_win()
splits.move_cursor_right()
assert(vim.api.nvim_get_current_win() ~= left and #sent == 0)
splits.move_cursor_right()
assert(table.remove(sent) == "direction=right")
splits.move_cursor_left()
assert(vim.api.nvim_get_current_win() == left and #sent == 0)
splits.move_cursor_left()
assert(table.remove(sent) == "direction=left")
vim.cmd("only | split")
local top = vim.api.nvim_get_current_win()
splits.move_cursor_down()
assert(vim.api.nvim_get_current_win() ~= top and #sent == 0)
splits.move_cursor_down()
assert(table.remove(sent) == "direction=down")
splits.move_cursor_up()
assert(vim.api.nvim_get_current_win() == top and #sent == 0)
splits.move_cursor_up()
assert(table.remove(sent) == "direction=up")
fail = true
splits.move_cursor_up()
assert(vim.api.nvim_get_current_win() == top)
assert(table.remove(sent) == "direction=up")
vim.wait(10)
print("smart-splits backend integration passed")

fail = false
vim.cmd("only | vsplit")
local width = vim.api.nvim_win_get_width(0)
splits.resize_right()
assert(vim.api.nvim_win_get_width(0) ~= width and #sent == 0)
splits.resize_down()
assert(table.remove(sent) == "direction=down/amount=3")
vim.cmd("only | split")
local height = vim.api.nvim_win_get_height(0)
splits.resize_down()
assert(vim.api.nvim_win_get_height(0) ~= height and #sent == 0)
splits.resize_left()
assert(table.remove(sent) == "direction=left/amount=3")
vim.cmd("only")
vim.keymap.set("n", "<F6>", splits.resize_right)
vim.api.nvim_feedkeys(vim.api.nvim_replace_termcodes("3<F6>", true, false, true), "xt", false)
assert(table.remove(sent) == "direction=right/amount=9")
fail = true
assert(backend.resize("up", { amount = 6 }))
assert(table.remove(sent) == "direction=up/amount=6")
vim.wait(10)
print("smart-splits resize integration passed")

fail = false
vim.cmd("vsplit")
local function press_resize(keys)
  vim.api.nvim_feedkeys(vim.api.nvim_replace_termcodes(keys, true, false, true), "xt", false)
end
for _, key in ipairs(spec.keys) do
  vim.keymap.set("n", key[1], key[2])
end
width = vim.api.nvim_win_get_width(0)
press_resize("<C-A-l>")
assert(vim.api.nvim_win_get_width(0) ~= width and #sent == 0)
width = vim.api.nvim_win_get_width(0)
local focused = vim.api.nvim_get_current_win()
press_resize("3<C-A-h>")
assert(table.remove(sent) == "direction=left/amount=9/side_only=true")
assert(vim.api.nvim_get_current_win() == focused and vim.api.nvim_win_get_width(0) == width)
has_divider = false
press_resize("<C-A-h>")
assert(table.remove(sent) == "direction=left/amount=3/side_only=true")
assert(vim.api.nvim_win_get_width(0) ~= width)
has_divider = true
vim.cmd("only | split")
height = vim.api.nvim_win_get_height(0)
press_resize("<C-A-k>")
assert(table.remove(sent) == "direction=up/amount=3/side_only=true")
assert(vim.api.nvim_win_get_height(0) == height)
fail = true
press_resize("<C-A-k>")
assert(table.remove(sent) == "direction=up/amount=3/side_only=true")
assert(vim.api.nvim_win_get_height(0) == height)
fail = false
press_resize("<C-A-h>")
assert(table.remove(sent) == "direction=left/amount=3")
assert(#sent == 0)
print("directional resize mappings passed")

fail = false
vim.env.REX_SESSION = ""
assert(backend.detect())
assert(backend.move("left"))
assert(table.remove(sent) == "direction=left")
vim.env.REX_SESSION = "session:legacy"
expected_session = "session:legacy"
assert(backend.detect())
assert(backend.move("right"))
assert(table.remove(sent) == "direction=right")
vim.env.REX_BLOCK = ""
assert(not backend.detect())
print("current and legacy Rex environment integration passed")
