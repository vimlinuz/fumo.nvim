vim.opt.rtp:prepend(".")
local f = require("fumo")
local artwork = { sample = dofile("tests/pattern.lua").cirno }
local events = require("fumo.events")
local attach, p = events.attach
events.attach = function(s)
	p = s
	attach(s)
end
f.setup({ artwork = artwork, character = "sample", animations = { hello = { frames = { 53, 54, 55 }, ms = 160 } } })
assert(f.status().character == "sample")
f.select("cirno")
f.play("hello")
assert(vim.wait(550, function()
	return p.pose == 54
end))
vim.cmd.FumoPlay("wave")
assert(p.action == "wave" and not p.clip)
assert(not pcall(f.setup, { animations = { bad = { frames = { 145 }, ms = 120 } } }))
assert(not pcall(f.setup, { animations = { wave = { frames = { 1 }, ms = 120 } } }))
f.stop()
print("Custom names and animations passed")
