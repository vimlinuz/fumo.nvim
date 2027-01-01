vim.opt.rtp:prepend(".")
local f = require("fumo")
local original = vim.fn.jobstart
local old = vim.fn.executable
local calls = 0
vim.fn.executable = function()
	return 1
end
vim.fn.jobstart = function()
	calls = calls + 1
	return -1
end
vim.g.neovide = true
vim.env.DISPLAY = ":99"
vim.env.WAYLAND_DISPLAY = "wayland-1"
f.setup({ renderer = "desktop" })
assert(f.status().renderer ~= "desktop" and calls == 0)
vim.env.WAYLAND_DISPLAY = nil
f.setup({ renderer = "desktop" })
assert(f.status().renderer ~= "desktop" and calls == 1)
f.stop()
vim.fn.jobstart = original
vim.fn.executable = old
print("Desktop fallback passed")

-- A failed write must retire the helper and rebuild the text frame,
-- even if motion is off and the pose never changes.
local stop, send = vim.fn.jobstop, vim.fn.chansend
local callbacks, stopped
vim.fn.executable = function()
	return 1
end
vim.fn.jobstart = function(_, opts)
	callbacks = opts
	return 42
end
vim.fn.jobstop = function(id)
	assert(id == 42)
	stopped = true
end
vim.fn.chansend = function(_, data)
	if data:match("^0 ") then
		return #data
	end
	return 0
end
f.setup({ renderer = "desktop", motion = "off" })
callbacks.on_stdout(42, { "ready", "" })
assert(f.status().renderer == "desktop")
assert(vim.wait(800, function()
	return stopped and f.status().renderer == "overlay"
end))
f.stop()
callbacks.on_exit()
callbacks.on_stdout(42, { "ready", "" })
assert(f.status().renderer == "stopped")
vim.fn.jobstop, vim.fn.chansend = stop, send
vim.fn.executable, vim.fn.jobstart = old, original
