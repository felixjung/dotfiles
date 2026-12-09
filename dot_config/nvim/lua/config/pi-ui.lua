-- Adapted from carderne/pi-nvim lua/pi-nvim/ui.lua at 0e4234ef (v0.2.7).
-- Session discovery and transport remain in the upstream plugin.
--[[
MIT License

Copyright (c) 2026 Chris Arderne

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
]]

local M = {}

--- Open the Pi send dialog as two floating windows.
--- @param opts { selection: table|nil }|nil
function M.open(opts)
  opts = opts or {}
  local pi = require("pi-nvim")
  local selection = opts.selection
  local file = vim.fn.expand("%:p")
  local rel_file = vim.fn.expand("%:.")
  local ft = vim.bo.filetype
  local send_buffer = false
  local source_buf = vim.api.nvim_get_current_buf()
  local buf_lines = vim.api.nvim_buf_get_lines(source_buf, 0, -1, false)

  -- Build info lines
  local file_info = "File: " .. (rel_file ~= "" and rel_file or "(no file)")
  local context_info
  if selection then
    local n = select(2, selection.text:gsub("\n", "")) + 1
    context_info =
      string.format("Selection: %d lines (%d-%d)", n, selection.start_line, selection.end_line)
  else
    context_info = "Send buffer: [ ] (Tab to toggle)"
  end

  -- Layout
  local info_height = 2
  local function dimensions()
    -- Reserve the command line and one row below the floating windows.
    local available = vim.o.lines - vim.o.cmdheight - 1
    if available < 7 or vim.o.columns < 4 then
      return nil
    end
    local width = math.max(1, math.min(100, math.floor(vim.o.columns * 0.8), vim.o.columns - 2))
    local max_height = math.min(12, available - info_height - 4)
    return {
      width = width,
      max_height = max_height,
      min_height = math.min(6, max_height),
      row = math.floor((available - info_height - 4 - max_height) / 2),
      col = math.floor((vim.o.columns - width - 2) / 2),
    }
  end
  local layout = dimensions()
  if not layout then
    vim.notify("Terminal too small for the Pi dialog", vim.log.levels.WARN)
    return
  end

  -- Accent highlights
  local accent_hl = vim.api.nvim_get_hl(0, { name = "Function", link = false })
  local normal_hl = vim.api.nvim_get_hl(0, { name = "Normal", link = false })
  local accent_fg = accent_hl.fg
  vim.api.nvim_set_hl(0, "PiNvimBorder", { fg = accent_fg, bg = normal_hl.bg })
  vim.api.nvim_set_hl(0, "PiNvimTitle", { fg = accent_fg, bg = normal_hl.bg })

  -- Top bubble: info
  local info_buf = vim.api.nvim_create_buf(false, true)
  vim.bo[info_buf].buftype = "nofile"
  vim.api.nvim_buf_set_lines(info_buf, 0, -1, false, {
    " " .. file_info,
    " " .. context_info,
  })
  vim.bo[info_buf].modifiable = false

  local info_win = vim.api.nvim_open_win(info_buf, false, {
    relative = "editor",
    width = layout.width,
    height = info_height,
    row = layout.row,
    col = layout.col,
    style = "minimal",
    border = "rounded",
    title = " pi ",
    title_pos = "center",
    zindex = 50,
    noautocmd = true,
    focusable = false,
  })
  vim.wo[info_win].winhl = "NormalFloat:Normal,FloatBorder:PiNvimBorder,FloatTitle:PiNvimTitle"
  vim.wo[info_win].cursorline = false

  -- Bottom bubble: prompt input
  local input_buf = vim.api.nvim_create_buf(false, true)
  vim.bo[input_buf].buftype = "nofile"
  vim.b[input_buf].completion = false
  vim.bo[input_buf].filetype = "pi-nvim-prompt"
  vim.api.nvim_buf_set_lines(input_buf, 0, -1, false, { "" })

  local input_row = layout.row + info_height + 2 -- +2 for info border
  local input_win = vim.api.nvim_open_win(input_buf, true, {
    relative = "editor",
    width = layout.width,
    height = layout.min_height,
    row = input_row,
    col = layout.col,
    style = "minimal",
    border = "rounded",
    title = " prompt ",
    title_pos = "center",
    zindex = 50,
    noautocmd = true,
  })
  vim.wo[input_win].winhl = "NormalFloat:Normal,FloatBorder:PiNvimBorder,FloatTitle:PiNvimTitle"
  vim.wo[input_win].wrap = true
  vim.wo[input_win].linebreak = false
  vim.wo[input_win].breakindent = false
  vim.wo[input_win].showbreak = ""

  -- Ask Neovim for display rows so wrapping, Unicode and tabs match the screen.
  local function resize_input()
    if not vim.api.nvim_win_is_valid(input_win) then
      return
    end
    local rows = vim.api.nvim_win_text_height(input_win, { start_row = 0, end_row = -1 }).all
    local new_height = math.max(layout.min_height, math.min(layout.max_height, rows))
    vim.api.nvim_win_set_height(input_win, new_height)
  end

  -- Highlight the visual selection in the source buffer while the dialog is open
  local sel_ns = nil
  if selection and vim.api.nvim_buf_is_valid(source_buf) then
    sel_ns = vim.api.nvim_create_namespace("pi_nvim_selection")
    for lnum = selection.start_line, selection.end_line do
      vim.api.nvim_buf_add_highlight(source_buf, sel_ns, "Visual", lnum - 1, 0, -1)
    end
  end

  -- Start in insert mode
  vim.cmd("noautocmd startinsert!")

  local closed = false
  local group = vim.api.nvim_create_augroup("PiPrompt" .. input_buf, { clear = true })

  local function close()
    if closed then
      return
    end
    closed = true
    vim.api.nvim_del_augroup_by_id(group)
    vim.cmd("noautocmd stopinsert")
    -- Remove selection highlight from source buffer
    if sel_ns and vim.api.nvim_buf_is_valid(source_buf) then
      vim.api.nvim_buf_clear_namespace(source_buf, sel_ns, 0, -1)
    end
    pcall(vim.api.nvim_win_close, input_win, true)
    pcall(vim.api.nvim_win_close, info_win, true)
    pcall(vim.api.nvim_buf_delete, input_buf, { force = true })
    pcall(vim.api.nvim_buf_delete, info_buf, { force = true })
  end

  local function update_context()
    if selection then
      return
    end
    local marker = send_buffer and "[x]" or "[ ]"
    local line = " Send buffer: " .. marker .. " (Tab to toggle)"
    vim.bo[info_buf].modifiable = true
    vim.api.nvim_buf_set_lines(info_buf, 1, 2, false, { line })
    vim.bo[info_buf].modifiable = false
  end

  local function send()
    local lines = vim.api.nvim_buf_get_lines(input_buf, 0, -1, false)
    local prompt_text = vim.fn.trim(table.concat(lines, "\n"))
    close()

    local message
    if selection then
      local header =
        string.format("%s lines %d-%d", selection.file, selection.start_line, selection.end_line)
      if prompt_text == "" then
        message = string.format(
          "Look at this code from %s:\n\n```%s\n%s\n```",
          header,
          selection.ft,
          selection.text
        )
      else
        message = string.format(
          "%s\n\nFrom %s:\n```%s\n%s\n```",
          prompt_text,
          header,
          selection.ft,
          selection.text
        )
      end
    elseif send_buffer and rel_file ~= "" then
      local content = table.concat(buf_lines, "\n")
      if prompt_text == "" then
        message = string.format("Look at this file %s:\n\n```%s\n%s\n```", rel_file, ft, content)
      else
        message =
          string.format("%s\n\nFile: %s\n```%s\n%s\n```", prompt_text, rel_file, ft, content)
      end
    elseif file ~= "" then
      if prompt_text == "" then
        message = string.format("Look at this file: %s", file)
      else
        message = string.format("File: %s\n\n%s", file, prompt_text)
      end
    else
      if prompt_text == "" then
        vim.notify("Nothing to send", vim.log.levels.WARN)
        return
      end
      message = prompt_text
    end

    pi.prompt(message)
  end

  local kopts = { buffer = input_buf, noremap = true, silent = true }

  vim.keymap.set("i", "<CR>", send, kopts)
  vim.keymap.set({ "i", "n" }, "<Esc>", close, kopts)
  vim.keymap.set({ "i", "n" }, "<C-c>", close, kopts)
  vim.keymap.set({ "i", "n" }, "<Tab>", function()
    if not selection then
      send_buffer = not send_buffer
      update_context()
    end
  end, kopts)

  vim.api.nvim_create_autocmd("VimResized", {
    group = group,
    callback = function()
      layout = dimensions()
      if not layout then
        close()
        return
      end
      vim.api.nvim_win_set_config(info_win, {
        relative = "editor",
        width = layout.width,
        row = layout.row,
        col = layout.col,
      })
      vim.api.nvim_win_set_config(input_win, {
        relative = "editor",
        width = layout.width,
        row = layout.row + info_height + 2,
        col = layout.col,
      })
      resize_input()
    end,
  })

  -- Resize window as text is typed
  vim.api.nvim_create_autocmd({ "TextChangedI", "TextChanged" }, {
    group = group,
    buffer = input_buf,
    callback = resize_input,
  })

  vim.api.nvim_create_autocmd({ "BufLeave", "BufWipeout" }, {
    group = group,
    buffer = input_buf,
    once = true,
    callback = function()
      vim.schedule(close)
    end,
  })
end

return M
