vim.opt.rtp:prepend(".")
local api = vim.api
local fumo = require("fumo")
local win = api.nvim_get_current_win()
local function float()
	for _, w in ipairs(api.nvim_list_wins()) do
		if w ~= win then
			return w
		end
	end
end
local function eventually(check, ms)
	assert(vim.wait(ms or 600, check, 20), "timed out")
end
local samples = dofile("tests/pattern.lua")
fumo.setup({ artwork = { cirno = {}, reimu = {} } })
assert(not float())
vim.cmd.FumoCharacter("reimu")
assert(not float())
assert(not pcall(fumo.select, "unknown"))
fumo.setup({ enabled = false, artwork = samples })
assert(not float())
vim.cmd.FumoToggle()
local w = float()
local buf = api.nvim_win_get_buf(w)
local function config()
	return api.nvim_win_get_config(w)
end
local function frame()
	return api.nvim_buf_get_lines(buf, 0, -1, false)
end
assert(api.nvim_get_current_win() == win and not config().focusable)
assert(#frame() == 11 and #api.nvim_buf_get_extmarks(buf, -1, 0, -1, {}) > 30)
for _, line in ipairs(frame()) do
	assert(vim.fn.strdisplaywidth(line) == 19)
end
local idle = frame()
local function stripe()
	return api.nvim_buf_get_extmarks(buf, -1, { 4, 0 }, { 4, -1 }, { details = true })[5][4].hl_group
end
local open = stripe()
eventually(function()
	return stripe() ~= open
end, 3200)
api.nvim_exec_autocmds("InsertCharPre", {})
eventually(function()
	return frame()[1] ~= idle[1]
end)
api.nvim_buf_set_lines(0, 0, -1, false, vim.fn["repeat"]({ string.rep("x", vim.o.columns - 1) }, vim.o.lines))
api.nvim_win_set_cursor(win, { vim.o.lines - 6, vim.o.columns - 7 })
vim.cmd.redraw()
eventually(function()
	return config().col == 1
end)
vim.o.columns = 12
eventually(function()
	return not float()
end)
vim.o.columns = 80
eventually(float)
vim.cmd.FumoCharacter("reimu")
assert(api.nvim_get_hl(0, { name = "Fumo98_97" }).bg == 0x78dfc2)
fumo.setup({ sleep_ms = 200, artwork = samples })
assert(not api.nvim_buf_is_valid(buf))
buf = api.nvim_win_get_buf(float())
eventually(function()
	return frame()[2] ~= idle[2]
end)
api.nvim_exec_autocmds("CursorMoved", {})
eventually(function()
	return frame()[2] == idle[2]
end)
vim.cmd.FumoToggle()
vim.wait(200)
assert(not float() and not api.nvim_buf_is_valid(buf))
assert(vim.fn.exists("#Fumo") == 0)
print("fumo smoke test passed")
