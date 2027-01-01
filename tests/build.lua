vim.opt.rtp:prepend(".")
local fumo = require("fumo")
local events = require("fumo.events")
local attach, p = events.attach
events.attach = function(state)
	p = state
	attach(p)
end
local pipe = vim.o.shellpipe
for _, name in ipairs({ "cirno", "reimu" }) do
	fumo.setup({ character = name, variant = "hd", behavior = "peek" })
	vim.o.makeprg = "false"
	vim.cmd("silent make!")
	assert(p.action == "faceplant" and vim.o.shellpipe == pipe)
	assert(vim.wait(900, function()
		return p.pose == 160
	end))
	assert(vim.wait(1700, function()
		return p.pose == 1
	end))
	vim.o.makeprg = "true"
	vim.cmd("silent lmake!")
	assert(p.action == "dance" and vim.o.shellpipe == pipe)
	assert(vim.wait(500, function()
		return p.pose ~= 1
	end))
	fumo.build(7)
	assert(p.action == "faceplant")
	fumo.build(0)
	assert(p.action == "dance")
	vim.o.shellpipe = ">%s 2>&1"
	vim.o.makeprg = "false"
	vim.cmd("silent make!")
	assert(p.action == "faceplant" and vim.o.shellpipe == ">%s 2>&1")
	vim.o.shellpipe = pipe
	fumo.stop()
	fumo.build(0)
	assert(p.action == "faceplant")
end
print("Build exit codes and restoration passed")
