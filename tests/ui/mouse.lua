vim.opt.rtp:prepend(".")
local api = vim.api
local f = require("fumo")
local e = require("fumo.events")
local attach, p = e.attach
e.attach = function(s)
	p = s
	attach(s)
end
vim.o.columns = 100
vim.o.lines = 40
vim.o.mouse = "a"
vim.o.mousetime = 0
vim.g.neovide = vim.env.FUMO_TEST_OVERLAY == "yes"
local mapped = vim.fn.maparg("<LeftMouse>", "n")
f.setup({ interactive = true, walk = true, size = 24 })
local win = api.nvim_get_current_win()
local function mouse(action, x, y)
	api.nvim_input_mouse("left", action, "", 0, y, x)
end
local x, y = p.col + 12, p.row + 6
local function check(ms, fn)
	vim.defer_fn(function()
		local ok, err = pcall(fn)
		if not ok then
			print(err)
			vim.cmd("cquit")
		end
	end, ms)
end
check(50, function()
	mouse("press", x, y)
end)
check(130, function()
	assert(p.grab)
	mouse("release", x, y)
end)
check(210, function()
	assert(p.action == "wave")
	mouse("press", x, y)
end)
check(300, function()
	mouse("drag", 44, 20)
end)
check(400, function()
	mouse("release", 44, 20)
end)
check(600, function()
	assert(p.col == 32 and p.row == 14 and not p.grab)
	assert(api.nvim_get_current_win() == win and vim.fn.mode() == "n")
	assert(vim.fn.maparg("<LeftMouse>", "n") == mapped)
	f.stop()
	print("Mouse pet and drag passed")
	vim.cmd("qa!")
end)
