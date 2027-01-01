vim.opt.rtp:prepend(".")
local api, diag = vim.api, vim.diagnostic
local fumo, anim = require("fumo"), require("fumo.animation")
local ns, other = api.nvim_create_namespace("first"), api.nvim_create_namespace("other")
local count = 0
local play = anim.play
anim.play = function(p, name, now)
	if name == "error" then
		count = count + 1
	end
	play(p, name, now)
end
local function report(message, severity)
	return { lnum = 0, col = 0, message = message, severity = severity or diag.severity.ERROR }
end
for _, name in ipairs({ "cirno", "reimu" }) do
	local background = api.nvim_create_buf(false, true)
	count = 0
	diag.set(ns, 0, { report("existing") })
	fumo.setup({ variant = "hd", character = name })
	diag.set(ns, 0, { report("existing") })
	diag.set(other, 0, { report("warn", diag.severity.WARN) })
	diag.set(ns, background, { report("hidden") })
	assert(count == 0)
	diag.set(ns, 0, { report("added"), report("existing") })
	diag.set(ns, 0, { report("existing"), report("added") })
	diag.set(other, 0, { report("added") })
	diag.reset(ns, 0)
	assert(count == 1)
	diag.reset(other, 0)
	diag.set(ns, 0, { report("added") })
	assert(count == 2)
	api.nvim_buf_delete(background, { force = true })
	fumo.stop()
	diag.reset(ns, 0)
end
print("New diagnostic errors passed")
