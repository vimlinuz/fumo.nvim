vim.opt.rtp:prepend(".")
local f = require("fumo")
local duo = require("fumo.duo")
local _, times = duo.config({ schedule = { enabled = true } })
for clock, expected in pairs({ ["05:59"] = "reimu", ["06:00"] = "cirno", ["17:59"] = "cirno", ["18:00"] = "reimu" }) do
	assert(duo.at(times, clock) == expected)
end
assert(not pcall(duo.config, { schedule = { enabled = true, times = { ["24:01"] = "cirno" } } }))
local e = require("fumo.events")
local attach, p = e.attach
e.attach = function(s)
	p = s.leader or s
	attach(s)
end
vim.o.lines = 36
vim.o.columns = 100
f.setup({ duo = { enabled = false } })
assert(not p.peer)
for _, mode in ipairs({ "normal", "reduced", "off" }) do
	f.setup({ motion = mode, duo = { enabled = true }, schedule = { enabled = true }, size = 28, character = "reimu" })
	local q = p.peer
	assert(f.status().partner == "cirno" and q.shown and p.col - q.col == 28)
	local x = duo.place(p, p.active + 5400, 43, 20, 1)
	assert((x < 43) == (mode == "normal"))
	f.build(0)
	vim.wait(550)
	if mode == "normal" then
		assert(p.pose == 333 and q.pose == 336)
		require("fumo.ambient").pet(q, vim.uv.now())
		local _, _, pose = duo.place(q, vim.uv.now(), 43, 20, 225)
		assert(pose == 225, "a pet interrupts the shared high five")
	end
	vim.o.columns = 26
	assert(vim.wait(500, function()
		return not q.shown and not p.shown
	end))
	vim.o.columns = 100
	assert(vim.wait(500, function()
		return q.shown and p.shown
	end))
	f.stop()
	assert(not vim.api.nvim_buf_is_valid(q.buf) and p.timer:is_closing())
end
f.setup({ duo = { enabled = true, social = false, chase = false, sit = false, high_five = false } })
assert(p.peer.col == 1)
f.build(0)
assert(not p.five)
f.stop()
print("Duo layout, high five, schedule and cleanup passed")
local clock = duo.clock
local time = "17:59"
duo.clock = function()
	return time
end
f.setup({ schedule = { enabled = true }, enabled = false })
time = "18:00"
f.start()
assert(f.status().character == "reimu")
f.select("cirno")
assert(f.status().character == "cirno")
f.stop()
time = "06:00"
f.start()
assert(f.status().character == "cirno")
f.stop()
duo.clock = clock
