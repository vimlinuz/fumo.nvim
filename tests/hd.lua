vim.opt.rtp:prepend(".")
local api = vim.api
local fumo = require("fumo")
local send = api.nvim_ui_send
api.nvim_ui_send = function()
	error("unexpected graphics escape")
end
vim.o.lines = 50
vim.o.columns = 100
for _, name in ipairs({ "cirno", "reimu" }) do
	local s = require("fumo.atlas").load(name, "hd")
	assert(s.width == 64 and s.height == 32 and #s.frames == 144)
	for _, f in ipairs(s.frames) do
		assert(#f == 4096)
	end
	fumo.setup({ variant = "hd", character = name })
	local w = api.nvim_list_wins()[2]
	assert(api.nvim_win_get_width(w) == 48)
	vim.cmd.FumoPlay("save")
	vim.wait(120)
	fumo.stop()
end
api.nvim_ui_send = send
print("HD fallback passed")
