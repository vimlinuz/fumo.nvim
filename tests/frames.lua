vim.opt.rtp:prepend(".")
local api = vim.api
for _, name in ipairs({ "cirno", "reimu" }) do
	local sprite = require("fumo.atlas").load(name)
	assert(#sprite.frames == 144)
	local buf = api.nvim_create_buf(false, true)
	for i, frame in ipairs(sprite.frames) do
		assert(#frame == 38 * 38 and frame:find("[^.]"))
		for pixel in frame:gmatch("[^.]") do
			assert(sprite.palette[pixel])
		end
		require("fumo.render").draw(buf, sprite, i)
		local marks = api.nvim_buf_get_extmarks(buf, -1, 0, -1, { details = true })
		assert(#marks == 19)
		for _, mark in ipairs(marks) do
			local width = 0
			for _, chunk in ipairs(mark[4].virt_text) do
				width = width + vim.fn.strdisplaywidth(chunk[1])
			end
			assert(width == 38)
		end
	end
	api.nvim_buf_delete(buf, { force = true })
end
print("Rendered all 288 frames")
