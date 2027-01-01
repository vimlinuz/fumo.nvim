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
