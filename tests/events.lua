vim.opt.rtp:prepend(".")
local api = vim.api
local render = require("fumo.render")
local draw = render.draw
local row
render.draw = function(buf, sprite, i)
	draw(buf, sprite, i)
	row = math.ceil(i / 16)
end
local function expect(n)
	assert(
		vim.wait(400, function()
			return row == n
		end),
		("Expected row %d, got %s"):format(n, row)
	)
end
local fumo = require("fumo")
api.nvim_buf_set_lines(0, 0, -1, false, { "hello" })
fumo.setup()
expect(1)
api.nvim_win_set_cursor(0, { 1, 2 })
api.nvim_exec_autocmds("CursorMoved", {})
expect(2)
api.nvim_win_set_cursor(0, { 1, 0 })
api.nvim_exec_autocmds("CursorMoved", {})
expect(3)
api.nvim_exec_autocmds("InsertCharPre", {})
expect(8)
api.nvim_exec_autocmds("CmdlineEnter", { pattern = "/" })
expect(9)
local tmp = vim.fn.tempname()
vim.cmd("silent write " .. vim.fn.fnameescape(tmp))
expect(19)
vim.diagnostic.set(
	api.nvim_create_namespace("test"),
	0,
	{ { lnum = 0, col = 0, message = "sample", severity = vim.diagnostic.severity.ERROR } }
)
expect(6)
vim.cmd.FumoPlay("wave")
expect(15)
fumo.stop()
fumo.setup({ character = "reimu", sleep_ms = 100 })
expect(7)
fumo.stop()
vim.cmd("enew!")
vim.fn.delete(tmp)
print("Editor reactions passed")
