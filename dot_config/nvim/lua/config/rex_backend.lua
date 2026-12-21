local M = { name = "Rex", protocol_version = "^3.0.0" }
local resize_keys = {
  left = "h",
  down = "j",
  up = "k",
  right = "l",
}
local opposite_keys = {
  left = "l",
  down = "k",
  up = "j",
  right = "h",
}

function M.detect()
  return vim.env.REX_BLOCK ~= nil and vim.env.REX_BLOCK ~= ""
end

local function request(action, direction, amount, side_only)
  local argv = {
    vim.env.REX_BIN_PATH or "rex",
    "--timeout",
    "1s",
    "do",
    action,
    "direction=" .. direction,
  }
  if amount then
    argv[#argv + 1] = "amount=" .. amount
  end
  if side_only then
    argv[#argv + 1] = "side_only=true"
  end
  -- New Rex terminals resolve the session from REX_BLOCK. Keep the explicit
  -- session when present for terminals started by older Rex versions.
  local session = vim.env.REX_SESSION
  if not session or session == "" then
    session = vim.env.REX_BLOCK
  end
  vim.list_extend(argv, { "-s", session, "-b", vim.env.REX_BLOCK, "--json" })
  local ok, result = pcall(function()
    return vim.system(argv, { text = true, timeout = 1500 }):wait()
  end)
  if not ok or result.code ~= 0 then
    vim.schedule(function()
      vim.notify_once(
        "Rex pane request failed; check the server configuration and Rex CLI on PATH",
        vim.log.levels.WARN
      )
    end)
  elseif side_only then
    local decoded, response = pcall(vim.json.decode, result.stdout)
    if decoded and type(response) == "table" and response.handled == false then
      return false
    end
  end
  -- A failed request may already have reached Rex. Consume the key to avoid a
  -- second resize locally or a wrapped focus move.
  return true
end

function M.move(direction)
  return request("smart_splits_focus", direction)
end

function M.resize(direction, opts)
  return request("smart_splits_resize", direction, (opts and opts.amount) or 3)
end

function M.resize_split(direction)
  local splits = require("smart-splits")
  if M.detect() then
    local window = vim.api.nvim_win_get_config(0)
    local current = vim.fn.winnr()
    -- Smart-splits already handles windows that fill the entire axis.
    if
      window.relative == ""
      and not window.external
      and vim.fn.winnr(resize_keys[direction]) == current
      and vim.fn.winnr(opposite_keys[direction]) ~= current
      and request("smart_splits_resize", direction, 3 * vim.v.count1, true)
    then
      return
    end
  end
  splits["resize_" .. direction]()
end

return M
