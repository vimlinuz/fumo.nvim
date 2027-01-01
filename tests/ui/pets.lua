vim.opt.rtp:prepend(".")
local f = require("fumo")
local e = require("fumo.events")
local attach, p = e.attach
e.attach = function(s)
	p = s.leader or s
	attach(s)
end
vim.o.mouse = "a"
vim.o.columns = 100
vim.o.lines = 40
f.setup({ duo = { enabled = true }, interactive = true, size = 24, blush = { enabled = true } })
local q = p.peer
local function mouse(action, x, y)
	vim.api.nvim_input_mouse("left", action, "", 0, y, x)
end
for i = 1, 3 do
	vim.defer_fn(function()
		mouse("press", q.col + 12, q.row + 6)
	end, i * 150)
	vim.defer_fn(function()
		mouse("release", q.col + 12, q.row + 6)
	end, i * 150 + 60)
end
vim.defer_fn(function()
	mouse("press", p.col + 12, p.row + 6)
end, 650)
vim.defer_fn(function()
	mouse("drag", 55, 18)
end, 720)
vim.defer_fn(function()
	mouse("release", 55, 18)
end, 800)
vim.defer_fn(function()
	if
		not (
			q.action == "embarrassed"
			and p.pin
			and not p.pets
			and p.col == 43
			and q.col == 19
			and vim.fn.mode() == "n"
		)
	then
		print(vim.inspect({ q.action, p.pin, p.pets, p.col, q.col, vim.fn.mode() }))
		vim.cmd("cquit")
	end
	f.stop()
	vim.cmd("qa!")
end, 1050)
