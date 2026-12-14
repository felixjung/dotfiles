-- Disable: change this in chezmoi source, apply init.lua, then reload Rex.
-- Disabled means no custom bindings or modes; independent actions stay in the palette.
local enabled = true
local root = debug.getinfo(1, "S").source:gsub("^@", ""):match("^(.*)/")
assert(loadfile(root .. "/lazygit.lua"))().register()
assert(loadfile(root .. "/scratch.lua"))().register()
local annotate_path = root .. "/plannotator/annotate.lua"
local annotate_file = io.open(annotate_path, "r")
if annotate_file then
  annotate_file:close()
  assert(loadfile(annotate_path))().setup({ placement = "split", keys = false, resume = false })
end
if enabled then
  assert(loadfile(root .. "/keys.lua"))()(root)
end
