vim.opt.rtp:prepend(".")
local ambient = require("fumo.ambient")
local a, b = { motion = "normal" }, { motion = "normal" }
a.blush = ambient.config({})
ambient.pet(a, 0)
assert(not a.pets and a.action == "wave")
a.blush = ambient.config({ blush = { enabled = true } })
b.blush = a.blush
for _, time in ipairs({ 100, 3000, 3500 }) do
	ambient.pet(a, time)
end
ambient.pet(b, 3600)
assert(#a.pets == 2 and #b.pets == 1)
ambient.pet(a, 4000)
assert(a.action == "embarrassed" and b.action == "wave")
ambient.pet(a, 4400)
assert(#a.pets == 0 and a.cooldown == 8000)
assert(not pcall(ambient.config, { blush = { count = -1 } }))
local f = require("fumo")
local events = require("fumo.events")
local attach, p = events.attach
events.attach = function(s)
	p = s.leader or s
	attach(s)
end
f.setup()
f.playback(true)
assert(not p.beat)
f.setup({ duo = { enabled = true }, music = { enabled = true, playerctl = false } })
f.playback(true)
assert(ambient.pose(p, p.beat + 600, 1) == 149)
assert(ambient.pose(p.peer, p.beat + 740, 1) == 149)
assert(require("fumo.duo").place(p, p.active + 5400, 43, 20, 1) == 43)
assert(not require("fumo.poses").hobby(p, p.active + 9000, 30000))
f.playback(false)
for _, state in ipairs({ p, p.peer }) do
	for _ = 1, 3 do
		ambient.pose(state, state.active + 800, 1)
	end
	assert(not state.bob)
end
assert(require("fumo.pacing").delay(p, p.active + 800) == 220)
assert(not p.beat)
f.play("save")
assert(ambient.pose(p, vim.uv.now(), 65) == 65)
f.stop()
local system = vim.system
local executable = vim.fn.executable
vim.fn.executable = function()
	return 1
end
local dead
vim.system = function(args, opts)
	assert(table.concat(args, " ") == "playerctl --follow status")
	opts.stdout(nil, "Play")
	opts.stdout(nil, "ing\n")
	return {
		kill = function()
			dead = true
		end,
	}
end
f.setup({ music = { enabled = true } })
assert(vim.wait(200, function()
	return p.beat
end))
f.stop()
assert(dead)
vim.fn.executable = executable
vim.system = system
print("Pet and playback checks passed")
local pets = system({ vim.v.progpath, "--clean", "--headless", "-i", "NONE", "+luafile tests/ui/pets.lua" }):wait(4000)
assert(pets.code == 0, pets.stderr)
