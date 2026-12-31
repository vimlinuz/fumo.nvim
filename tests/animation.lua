vim.opt.rtp:prepend(".")
local anim = require("fumo.animation")
local p = { active = 0 }
assert(anim.frame(p, 0, 30000) == 1)
assert(anim.frame(p, 3850, 30000) == 12)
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
