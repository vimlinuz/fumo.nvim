vim.opt.rtp:prepend(".")
local pace = require("fumo.pacing")
local p = { shown = true, active = 0, motion = "normal", sleep_ms = 30000 }
assert(pace.delay(p, 100) == 220)
p.duo = { social = false, chase = false }
assert(pace.delay(p, 2100) == 220 and pace.delay(p, 4000) == 220)
p.duo.chase = true
assert(pace.delay(p, 4000) == 40)
p.duo = nil
p.graphics = true
assert(pace.delay(p, 100) == 80)
p.action, p.until_ms = "save", 800
assert(pace.delay(p, 100) == 40)
p.shown = false
assert(pace.delay(p, 100) == 320)
p.motion = "reduced"
assert(pace.still(p, 0) == 300 and pace.still(p, 720) == 300)
p.action = "faceplant"
assert(pace.still(p, 100) == 292 and pace.still(p, 600) == 292)
p.beat = 500
assert(pace.still(p, 820) == 284 and pace.still(p, 32000) == 97)
local f = require("fumo")
local events = require("fumo.events")
local attach, s = events.attach
events.attach = function(v)
	s = v
	attach(v)
end
f.setup({ motion = "reduced" })
f.play("embarrassed")
assert(vim.wait(300, function()
	return s.pose == 292
end))
f.stop()
print("Pacing and static feedback passed")
