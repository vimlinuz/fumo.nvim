vim.opt.rtp:prepend(".")
local api = vim.api
for _, name in ipairs({ "cirno", "reimu" }) do
	for _, size in ipairs({ "compact", "full" }) do
		local width = size == "compact" and 28 or 38
		local sprite = require("fumo.atlas").load(name, size)
		assert(#sprite.frames == 144)
		local buf = api.nvim_create_buf(false, true)
		for i, frame in ipairs(sprite.frames) do
			assert(#frame == width * width and frame:find("[^.]"))
			for pixel in frame:gmatch("[^.]") do
				assert(sprite.palette[pixel])
			end
			require("fumo.render").draw(buf, sprite, i)
			local marks = api.nvim_buf_get_extmarks(buf, -1, 0, -1, { details = true })
			assert(#marks == width / 2)
			for _, mark in ipairs(marks) do
				local width = 0
				for _, chunk in ipairs(mark[4].virt_text) do
					width = width + vim.fn.strdisplaywidth(chunk[1])
				end
				assert(width == sprite.width)
			end
		end
		api.nvim_buf_delete(buf, { force = true })
	end
end
print("Rendered all 576 frames")
