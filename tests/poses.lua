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
