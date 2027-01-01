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
local draws
require("fumo.kitty").open = function()
	return {
		clear = function() end,
		draw = function(frame, row, col, width, height, full)
			assert(row + height == vim.o.lines - vim.o.cmdheight - 2)
			assert(frame >= 1 and frame <= 336 and col >= 0 and col + width <= vim.o.columns)
			assert(full == 12 and width == 24)
			draws[height] = true
		end,
	}
end
for _, name in ipairs({ "cirno", "reimu" }) do
	draws = {}
	fumo.setup({ variant = "hd", behavior = "peek", character = name, size = 24 })
	assert(vim.wait(800, function()
		return draws[12] and p.visible == 12
	end))
	draws = {}
	fire("FocusGained")
	local first = p.returned
	assert(first)
	vim.wait(100)
	fire("VimResume")
	assert(first == p.returned)
	assert(vim.wait(900, function()
		return draws[11] and draws[12]
	end))
	vim.wait(700)
	p.active = vim.uv.now() - 31000
	assert(vim.wait(900, function()
		return p.visible == 9 and p.pose >= 97 and p.pose <= 112
	end))
	draws = {}
	fire("VimResume")
	assert(vim.wait(900, function()
		return draws[10] and draws[11] and draws[12] and p.pose == 1
	end))
	fumo.stop()
end
for _, mode in ipairs({ "off", "reduced" }) do
	fumo.setup({ motion = mode, behavior = "peek" })
	fire("FocusGained")
	assert(not p.returned)
	fumo.stop()
end
print("Return peek passed")
