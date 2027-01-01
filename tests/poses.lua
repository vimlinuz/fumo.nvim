vim.opt.rtp:prepend(".")
for _, name in ipairs({ "cirno", "reimu" }) do
	for _, width in ipairs({ 12, 24, 37, 64, 96 }) do
		local frames = require("fumo.atlas").poses(name, width)
		for i = 1, 112 do
			assert(#frames[i] == width * math.ceil(width / 2) * 2 and frames[i]:find("[^.]"))
		end
		if width == 64 then
			assert(frames[8] ~= frames[16] and frames[77] ~= frames[84])
		end
	end
end
print("Indexed poses passed")
local poses = require("fumo.poses")
local anim = require("fumo.animation")
for _, name in ipairs({ "cirno", "reimu" }) do
	local p = { character = name, motion = "normal", active = 0 }
	for i, key in ipairs({ "read", "tea", "draw", "nap" }) do
		assert(poses.hobby(p, 8200 + 5300 * (i - 1), 30000) == key)
	end
	assert(not poses.hobby(p, 8200, 9000))
	for key in pairs(poses.durations) do
		anim.play(p, key, 0)
		local seen = false
		for t = 0, p.until_ms - 1, 40 do
			local frame = poses.sample(p, t, anim.frame(p, t, 30000), 0, 0, 30000)
			assert(frame <= 336)
			seen = seen or frame > 224
		end
		assert(seen, key)
		p.gesture, p.air = nil, nil
	end
	anim.play(p, "read", 0)
	for t = 0, 600, 40 do
		poses.sample(p, t, 1, 0, 0, 30000)
	end
	anim.play(p, "type", 600)
	for i = 1, 3 do
		assert(poses.sample(p, 600 + i * 40, 113, 0, 0, 30000) == 256 - i * 2)
	end
	assert(poses.sample(p, 760, 113, 0, 0, 30000) == 113)
end
