vim.opt.rtp:prepend(".")
local api = vim.api
local fumo = require("fumo")
local function dimensions(w)
	for _, win in ipairs(api.nvim_list_wins()) do
		local cfg = api.nvim_win_get_config(win)
		if cfg.relative == "editor" then
			return cfg.width == w and cfg.height == math.ceil(w / 2)
		end
	end
	return w == 0
end
local function expect(w)
	assert(
		vim.wait(500, function()
			return dimensions(w)
		end),
		"expected width " .. w
	)
end
vim.o.lines = 64
vim.o.columns = 120
for _, size in ipairs({ 12, 23, 24, 28, 38, 48, 96 }) do
	fumo.setup({ size = size })
	expect(size)
	vim.cmd.FumoCharacter("reimu")
	expect(size)
	vim.cmd.FumoPlay("wave")
	vim.wait(90)
end
for _, size in ipairs({ 11, 97, 24.5, false, "24" }) do
	assert(not pcall(fumo.setup, { size = size }))
end
vim.o.columns = 23
expect(20)
vim.o.lines = 12
expect(14)
vim.o.lines = 10
expect(0)
vim.o.columns = 120
vim.o.lines = 64
expect(96)
fumo.stop()
print("Sizing and recovery passed")
