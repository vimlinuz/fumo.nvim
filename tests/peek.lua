vim.opt.rtp:prepend(".")
local api = vim.api
local fumo = require("fumo")
for _, name in ipairs({ "cirno", "reimu" }) do
	fumo.setup({ behavior = "peek", size = 24, character = name })
	local win = api.nvim_list_wins()[2]
	local function height()
		local cfg = api.nvim_win_get_config(win)
		assert(cfg.row + cfg.height == vim.o.lines - vim.o.cmdheight - 2)
		assert(not cfg.focusable and api.nvim_get_current_win() ~= win)
		return cfg.height
	end
	assert(height() == 9)
	assert(vim.wait(800, function()
		return height() == 12
	end))
	assert(vim.wait(2500, function()
		return height() == 9
	end))
	vim.cmd.FumoPlay("wave")
	assert(vim.wait(800, function()
		return height() == 12
	end))
	fumo.stop()
end
print("Peek passed")
