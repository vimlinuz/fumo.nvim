vim.opt.rtp:prepend(".")
local f = require("fumo")
local atlas = require("fumo.atlas")
local s = require("fumo.size").scale(atlas.load("cirno", "hd"), 40)
for i = 1, 144 do
	assert(#s.frames[i] == 1600)
end
assert(vim.tbl_count(s.frames) == 24)
assert(not pcall(f.setup, { renderer = "foo" }))
f.setup({ renderer = "blocks", variant = "hd" })
assert(f.status().renderer == "blocks")
vim.api.nvim_set_hl(0, "Normal", { bg = 0x214365 })
vim.api.nvim_exec_autocmds("ColorScheme", {})
assert(vim.wait(500, function()
	for k, v in pairs(vim.api.nvim_get_hl(0, {})) do
		if k:match("^FumoPairX_") and v.bg == 0x214365 then
			return true
		end
	end
end))
f.stop()
atlas.load = function()
	error("unexpected text atlas read")
end
require("fumo.kitty").open = function()
	return { clear = function() end, draw = function() end }
end
f.setup({ variant = "hd" })
assert(f.status().renderer == "kitty")
f.select("reimu")
assert(f.status().renderer == "kitty")
f.stop()
print("Renderer, cache bound and palette refresh passed")
