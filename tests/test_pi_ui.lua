-- Run from the source root: nvim --headless -u NONE -l tests/test_pi_ui.lua
local root = vim.fn.getcwd()
package.path = root .. "/dot_config/nvim/lua/?.lua;" .. package.path
local sent = {}
package.loaded["pi-nvim"] = {
	prompt = function(message)
		sent[#sent + 1] = message
	end,
}
local ui = dofile(
	vim.env.PI_UI_SOURCE or (root .. "/dot_config/nvim/lua/config/pi-ui.lua")
)

local function equal(expected, actual)
	assert(
		vim.deep_equal(expected, actual),
		vim.inspect({ expected = expected, actual = actual })
	)
end

local function open(selection)
	ui.open({ selection = selection })
	local win = vim.api.nvim_get_current_win()
	return win, vim.api.nvim_win_get_buf(win)
end

local function key(buf, lhs, mode)
	for _, map in ipairs(vim.api.nvim_buf_get_keymap(buf, mode or "n")) do
		if map.lhs == lhs then
			map.callback()
			vim.wait(10)
			return
		end
	end
	error("Missing mapping: " .. lhs)
end

local function changed(buf, lines)
	vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
	vim.api.nvim_exec_autocmds("TextChanged", { buffer = buf })
end

local function fits()
	for _, win in ipairs(vim.api.nvim_list_wins()) do
		local cfg = vim.api.nvim_win_get_config(win)
		if cfg.relative == "editor" then
			assert(cfg.row >= 0 and cfg.col >= 0)
			assert(cfg.row + cfg.height + 2 <= vim.o.lines - vim.o.cmdheight - 1)
			assert(cfg.col + cfg.width + 2 <= vim.o.columns)
		end
	end
end

vim.o.columns, vim.o.lines = 160, 50
vim.cmd("file /tmp/pi-ui-source.lua")
vim.bo.filetype = "lua"
vim.api.nvim_buf_set_lines(0, 0, -1, false, { "local answer = 42" })
local source = vim.api.nvim_get_current_buf()
local win, buf = open()
equal(100, vim.api.nvim_win_get_width(win))
equal(6, vim.api.nvim_win_get_height(win))
equal(false, vim.b[buf].completion)
equal("pi-nvim-prompt", vim.bo[buf].filetype)
fits()

changed(buf, vim.fn["repeat"]({ "line" }, 20))
equal(12, vim.api.nvim_win_get_height(win))
changed(buf, { "" })
equal(6, vim.api.nvim_win_get_height(win))
-- Wide Unicode characters must be counted as cells, not UTF-8 bytes.
changed(buf, { string.rep("界", 300) })
equal(6, vim.api.nvim_win_get_height(win))
changed(buf, { string.rep("界", 301) })
equal(7, vim.api.nvim_win_get_height(win))

vim.o.columns, vim.o.lines = 60, 16
vim.api.nvim_exec_autocmds("VimResized", {})
equal(48, vim.api.nvim_win_get_width(win))
fits()
key(buf, "<Esc>")
equal(0, #sent)
equal(source, vim.api.nvim_get_current_buf())
equal(nil, vim.b[source].completion)

vim.o.columns, vim.o.lines = 160, 50
win, buf = open()
changed(buf, { "Explain this" })
key(buf, "<CR>", "i")
equal("File: /tmp/pi-ui-source.lua\n\nExplain this", sent[1])

win, buf = open()
key(buf, "<Tab>")
changed(buf, { "Explain the buffer" })
key(buf, "<CR>", "i")
assert(sent[2]:find("local answer = 42", 1, true))

win, buf = open({
	text = "answer",
	file = "source.lua",
	start_line = 2,
	end_line = 2,
	ft = "lua",
})
changed(buf, { "Explain selection" })
key(buf, "<CR>", "i")
equal(
	"Explain selection\n\nFrom source.lua lines 2-2:\n```lua\nanswer\n```",
	sent[3]
)

-- Cancelling must remove the global resize callback and all floating windows.
for _ = 1, 3 do
	win, buf = open()
	key(buf, "<C-C>")
end
equal(3, #sent)
equal(1, #vim.api.nvim_list_wins())
for _, ac in ipairs(vim.api.nvim_get_autocmds({ event = "VimResized" })) do
	assert(not (ac.group_name or ""):match("^PiPrompt"))
end

vim.o.columns, vim.o.lines = 40, 10
win, buf = open()
fits()
key(buf, "<Esc>")
print(
	"Pi dialog checks passed: layout, Unicode wrapping, resize, completion isolation, send/context, cancellation and cleanup"
)
