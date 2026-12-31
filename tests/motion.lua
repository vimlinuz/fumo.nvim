vim.opt.rtp:prepend(".")
local motion = require("fumo.motion")
local anim = require("fumo.animation")
for _, character in ipairs({ "cirno", "reimu" }) do
	local p = { character = character, active = 0 }
	anim.play(p, "dance", 0)
	local prev, high, far = 0, 0, 0
	for t = 0, motion.duration, 40 do
		local frame, x, y = motion.sample(p, t, anim.frame(p, t, 30000), 30000)
		assert(frame >= 1 and frame <= 144 and x >= 0 and y >= 0)
		assert(math.abs(x - prev) < 1)
		high, far, prev = math.max(high, y), math.max(far, x), x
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
