vim.opt.rtp:prepend(".")
local fumo = require("fumo")
for _, name in ipairs({ "cirno", "reimu" }) do
	local s = require("fumo.chibi").load(name)
	for _, pixels in ipairs(s.frames) do
		assert(#pixels == 576)
		for k in pixels:gmatch("[^.]") do
			assert(s.palette[k])
		end
	end
	assert(s.frames[1]:find("ia") and s.frames[1] ~= s.frames[12])
end
fumo.setup({ variant = "chibi" })
for _, name in ipairs({ "cirno", "reimu" }) do
	vim.cmd.FumoCharacter(name)
	local win = vim.api.nvim_list_wins()[2]
	assert(vim.api.nvim_win_get_width(win) == 24)
	vim.cmd.FumoPlay("wave")
	vim.wait(150)
end
fumo.stop()
print("Chibi passed")
