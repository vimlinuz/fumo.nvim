vim.opt.rtp:prepend(".")
local anim = require("fumo.animation")
local p = { active = 0 }
local random = vim.uv.random
local seed = 0
vim.uv.random = function()
	seed = seed + 1
	return string.char(0, seed)
end
local now = 0
assert(anim.frame(p, now, 30000) == 1)
for i = 1, 4 do
	local at = p.blinkAt
	assert(at - now == 2400 + i)
	assert(anim.frame(p, at - 1, 30000) == 1)
	assert(anim.frame(p, at, 30000) == 11)
	assert(anim.frame(p, at + 100, 30000) == 12)
	assert(anim.frame(p, at + 180, 30000) == 13)
	now = at + 240
	assert(anim.frame(p, now, 30000) == 1)
end
vim.uv.random = random
p.active = p.blinkAt
assert(anim.frame(p, p.active, 30000) == 1)
p.active = 0
assert(anim.frame(p, 30000, 30000) == 97)
for row, name in ipairs({ "idle", "right", "left", "wave", "save", "error", "sleep", "type", "search" }) do
	p = { active = 0 }
	anim.play(p, name, 100)
	assert(anim.frame(p, 100, 30000) == (row - 1) * 16 + 1)
	assert(anim.frame(p, p.until_ms - 1, 30000) == row * 16)
	assert(anim.frame(p, p.until_ms, 30000) == 1)
end
anim.play(p, "type", 5000)
anim.play(p, "type", 5200)
assert(anim.frame(p, 5200, 30000) == 118)
print("Animation timing passed")
