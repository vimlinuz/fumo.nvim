vim.opt.rtp:prepend(".")
local api = vim.api
local set = api.nvim_buf_set_extmark
local draw = require("fumo.render").draw
local writes = 0
api.nvim_buf_set_extmark = function(...)
	writes = writes + 1
	return set(...)
end
for _, name in ipairs({ "cirno", "reimu" }) do
	local sprite = require("fumo.atlas").load(name)
	local buf = api.nvim_create_buf(false, true)
	writes = 0
	for frame = 1, 144 do
		draw(buf, sprite, frame)
	end
	assert(writes < 144 * sprite.height)
	print(name, writes, "row writes for 144 frames")
	local total = writes
	draw(buf, sprite, 144)
	assert(writes == total)
	sprite.groups = nil
	draw(buf, sprite, 144)
	assert(writes == total + sprite.height)
end
api.nvim_buf_set_extmark = set
