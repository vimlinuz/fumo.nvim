vim.opt.rtp:prepend(".")
local anim = require("fumo.animation")
for _, name in ipairs({ "cirno", "reimu" }) do
	local pose = dofile("scripts/layers.lua")(name, function(_, x, y)
		return x, y
	end)
	local tilt, breath = pose(8), pose(25)
	local headX = tilt(82, 96)
	assert(math.abs(headX - 82) > 2)
	for _, anchor in ipairs({ { 80, 145 }, { 104, 159 }, { 68, 172 } }) do
		local x, y = tilt(unpack(anchor))
		assert(x == anchor[1] and y == anchor[2])
	end
	assert(select(2, breath(100, 140)) > 142)
	assert(select(2, breath(68, 172)) == 172)
	local p = { motion = "normal", graphics = true, character = name }
	anim.play(p, "tilt", 100)
	assert(anim.frame(p, 500, 30000) == 152)
	assert(anim.frame(p, 1100, 30000) == 220)
	local i = anim.frame(p, 1420, 30000)
	assert(i >= 161 and i <= 192)
end
print("Anchors and breathing passed")
