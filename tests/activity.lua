vim.opt.rtp:prepend(".")
local api, fumo = vim.api, require("fumo")
local events = require("fumo.events")
local attach, p = events.attach
events.attach = function(state)
	p = state
	attach(p)
end
local function pose(first, last)
	assert(
		vim.wait(600, function()
			return p.pose >= first and p.pose <= last
		end),
		tostring(p.pose)
	)
end
local path = vim.fn.tempname()
for _, name in ipairs({ "cirno", "reimu" }) do
	fumo.setup({ character = name, variant = "hd", behavior = "peek" })
	assert(p.blinkAt - p.active >= 2400 and p.blinkAt - p.active < 4900)
	p.blinkAt = vim.uv.now()
	pose(11, 13)
	p.active = vim.uv.now() - 31000
	pose(97, 112)
	api.nvim_exec_autocmds("InsertEnter", {})
	pose(1, 1)
	for _, pattern in ipairs({ "/", "?" }) do
		api.nvim_exec_autocmds("CmdlineEnter", { pattern = pattern })
		pose(129, 144)
		vim.cmd("silent write! " .. vim.fn.fnameescape(path))
		pose(301, 316)
	end
	fumo.stop()
end
vim.fn.delete(path)
print("Both characters blink, sleep, wake, search and jump")
