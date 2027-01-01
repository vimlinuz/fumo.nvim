vim.opt.rtp:prepend(".")
local anim = require("fumo.animation")
local api = vim.api
local fumo = require("fumo")
for _, mode in ipairs({ "normal", "reduced", "off" }) do
	local p = { motion = mode }
	anim.play(p, "type", 0)
	anim.play(p, "type", 400)
	assert(anim.frame(p, 1100, 30000) == 1)
	if mode == "normal" then
		assert(anim.frame(p, 1220, 30000) == 145)
		assert(anim.frame(p, 1620, 30000) == 152)
		assert(anim.frame(p, 2099, 30000) == 145)
		assert(anim.frame(p, 2100, 30000) == 1 and not p.tiltAt)
		anim.play(p, "type", 2200)
		anim.play(p, "save", 3000)
		assert(not p.tiltAt)
		anim.play(p, "type", 5000)
		assert(anim.frame(p, 5900, 900) == 97 and not p.tiltAt)
	else
		assert(not p.tiltAt)
	end
end
local attach = require("fumo.events").attach
local p
require("fumo.events").attach = function(state)
	p = state
	attach(state)
end
local function fire(event)
	api.nvim_exec_autocmds(event, {})
end
for _, name in ipairs({ "cirno", "reimu" }) do
	fumo.setup({ variant = "hd", size = 24, character = name })
	fire("InsertCharPre")
	fire("CursorMovedI")
	assert(p.tiltAt)
	fire("InsertLeave")
	assert(not p.tiltAt)
	fire("InsertCharPre")
	assert(vim.wait(1600, function()
		return p.pose == 152
	end))
	assert(p.sprite.tilts[152] ~= p.sprite.frames[1])
	fire("InsertCharPre")
	assert(vim.wait(300, function()
		return p.pose >= 113 and p.pose <= 128
	end))
	fire("FocusLost")
	assert(not p.tiltAt)
	fumo.stop()
	assert(p.timer:is_closing())
end
print("Typing pause passed")
