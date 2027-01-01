vim.opt.rtp:prepend(".")
local anim = require("fumo.animation")
local p = { motion = "normal" }
anim.play(p, "faceplant", 0)
for _, t in ipairs({ 440, 900 }) do
	assert(anim.frame(p, t, 30000) == 160)
end
assert(anim.frame(p, 1500, 30000) == 153)
assert(anim.frame(p, 1680, 30000) == 1)
for _, name in ipairs({ "cirno", "reimu" }) do
	local sprite = require("fumo.atlas").load(name, "hd")
	sprite.character = name
	local buf = vim.api.nvim_create_buf(false, true)
	for i = 153, 160 do
		require("fumo.render").draw(buf, sprite, i)
		assert(sprite.tilts[i]:find("[^.]") and sprite.tilts[i] ~= sprite.tilts[i - 1])
	end
	vim.api.nvim_buf_delete(buf, { force = true })
end
print("Faceplant and recovery passed")
