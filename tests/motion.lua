vim.opt.rtp:prepend(".")
local motion = require("fumo.motion")
local anim = require("fumo.animation")
for _, character in ipairs({ "cirno", "reimu" }) do
	local p = { character = character, active = 0 }
	anim.play(p, "dance", 0)
	local prev, high, far = 0, 0, 0
	for t = 0, motion.duration, 40 do
		local frame, x, y = motion.sample(p, t, anim.frame(p, t, 30000), 30000)
		assert(frame >= 1 and frame <= 144 and x >= 0 and y >= -1)
		assert(math.abs(x - prev) < 1)
		high, far, prev = math.max(high, y), math.max(far, x), x
	end
	if character == "reimu" then
		local pose, _, dip = motion.sample(p, 2040, 1, 30000)
		assert(pose == 12 and dip == -1)
	end
	assert(prev == 0 and high > 1.8 and far == (character == "cirno" and 4 or 3))
	local _, shift = motion.sample(p, 12560, 1, 30000)
	assert(shift == 1)
	for _, mode in ipairs({ "reduced", "off" }) do
		p.motion = mode
		local frame, x, y = motion.sample(p, 410, 1, 30000)
		assert(x == 0 and y == 0 and (mode ~= "off" or frame == 1))
	end
end
print("Motion curves passed")
local api = vim.api
local fumo = require("fumo")
local original = api.nvim_get_current_win()
local function pos()
	local win = api.nvim_list_wins()[2]
	assert(win and api.nvim_get_current_win() == original)
	local cfg = api.nvim_win_get_config(win)
	assert(cfg.row >= 1 and cfg.col >= 1 and cfg.row + cfg.height < vim.o.lines - vim.o.cmdheight)
	assert(cfg.col + cfg.width < vim.o.columns)
	return cfg.col
end
vim.o.columns = 80
vim.o.lines = 28
for _, character in ipairs({ "cirno", "reimu" }) do
	fumo.setup({ variant = "chibi", behavior = "peek", character = character })
	local start = pos()
	vim.cmd.FumoPlay("dance")
	assert(vim.wait(1200, function()
		return pos() <= start - 2
	end))
	vim.o.columns = 18
	vim.o.lines = 13
	vim.wait(200)
	pos()
	vim.o.columns = 80
	vim.o.lines = 28
	fumo.stop()
end
for _, mode in ipairs({ "reduced", "off" }) do
	fumo.setup({ motion = mode })
	local start = pos()
	vim.cmd.FumoPlay("dance")
	vim.wait(450)
	assert(pos() == start)
	fumo.stop()
end
assert(not pcall(fumo.setup, { motion = "invalid" }))
print("Dance, reduced motion and grid bounds passed")
local cirno = { character = "cirno" }
anim.play(cirno, "dance", 0)
for _, t in ipairs({ 1060, 1200, 1400 }) do
	local pose, x, y = motion.sample(cirno, t, 1, 30000)
	assert(pose == 1 and x == 4 and y == 0)
end
for _, name in ipairs({ "cirno", "reimu" }) do
	local p = { character = name }
	anim.play(p, "orbit", 0)
	assert(p.until_ms == 3100)
	local _, x, y = motion.sample(p, 775, 1, 30000)
	assert(math.abs(x - 2) < 0.01 and y == (name == "cirno" and 1 or -1))
end
print("Landing and orbit passed")
