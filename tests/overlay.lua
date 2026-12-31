vim.opt.rtp:prepend(".")
vim.g.neovide = true
local api = vim.api
local fumo = require("fumo")
vim.o.lines = 40
vim.o.columns = 100
api.nvim_buf_set_lines(0, 0, -1, false, vim.fn["repeat"]({ string.rep("x", 95) }, 80))
vim.cmd.redraw()
local tick = api.nvim_buf_get_changedtick(0)
local ns = api.nvim_get_namespaces()
fumo.setup()
ns = api.nvim_get_namespaces()["fumo.overlay"]
local function marks()
	return api.nvim_buf_get_extmarks(0, ns, 0, -1, { details = true })
end
assert(#api.nvim_list_wins() == 1 and #marks() > 8)
for _, m in ipairs(marks()) do
	for _, chunk in ipairs(m[4].virt_text) do
		assert(not chunk[1]:find(" "))
	end
end
local first = vim.inspect(marks())
vim.wait(140)
assert(first == vim.inspect(marks()))
vim.cmd.FumoCharacter("reimu")
assert(#marks() > 0 and first ~= vim.inspect(marks()))
api.nvim_win_set_cursor(0, { 29, 89 })
vim.cmd.redraw()
assert(vim.wait(400, function()
	local m = marks()[1]
	return m and m[4].virt_text_win_col < 40
end))
fumo.stop()
assert(#marks() == 0 and api.nvim_buf_get_changedtick(0) == tick)
api.nvim_buf_set_lines(0, 0, -1, false, { "short" })
vim.cmd.redraw()
fumo.setup()
assert(vim.wait(400, function()
	return #marks() == 1 and marks()[1][4].virt_lines ~= nil
end))
fumo.stop()
assert(#marks() == 0)
print("Overlay passed")

-- Peek crops the lower body. The last visible row stays anchored while
-- the first visible row rises, including after a character switch.
api.nvim_buf_set_lines(0, 0, -1, false, vim.fn["repeat"]({ "code" }, 80))
api.nvim_win_set_cursor(0, { 1, 0 })
vim.cmd.redraw()
fumo.setup({ variant = "chibi", behavior = "peek", size = 24 })
for _, name in ipairs({ "cirno", "reimu" }) do
	vim.cmd.FumoCharacter(name)
	local first = marks()
	assert(#first > 0)
	local initial = first[1][2]
	assert(vim.wait(800, function()
		local m = marks()[1]
		return m and m[2] <= initial - 2
	end))
	for _, mark in ipairs(marks()) do
		assert(mark[2] < vim.o.lines - vim.o.cmdheight - 2)
	end
end
fumo.stop()
assert(#marks() == 0)
print("Chibi Peek overlay passed")
