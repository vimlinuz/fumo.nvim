vim.opt.rtp:prepend(".")
local api = vim.api
local f = require("fumo")
local e = require("fumo.events")
local attach, p = e.attach
e.attach = function(s)
	p = s
	attach(s)
end
local mouse = vim.system({ vim.v.progpath, "--clean", "--headless", "-i", "NONE", "+luafile tests/ui/mouse.lua" })
	:wait(4000)
assert(mouse.code == 0, mouse.stderr)
local overlay = vim.system(
	{ vim.v.progpath, "--clean", "--headless", "-i", "NONE", "+luafile tests/ui/mouse.lua" },
	{ env = { FUMO_TEST_OVERLAY = "yes" } }
):wait(4000)
assert(overlay.code == 0, overlay.stderr)
vim.o.lines = 40
vim.o.columns = 110
api.nvim_buf_set_lines(0, 0, -1, false, vim.fn["repeat"]({ string.rep("x", 100) }, 80))
vim.cmd("vnew")
vim.cmd("wincmd H")
vim.cmd.redraw()
local win = api.nvim_get_current_win()
f.setup({ size = 24, avoid_code = true })
assert(p.col == 1, vim.inspect({ p.col, p.spans }))
vim.wait(300)
assert(p.col == 1 and api.nvim_get_current_win() == win)
vim.o.columns = 90
vim.cmd.redraw()
vim.wait(300)
assert(p.col >= 1 and p.col + 24 <= 90)
f.stop()
vim.cmd("only!")
for _, mode in ipairs({ "normal", "reduced", "off" }) do
	f.setup({ walk = true, motion = mode })
	p.nextWalk = 0
	local x = p.col
	vim.wait(500)
	assert((p.col < x) == (mode == "normal"))
	if mode == "normal" then
		local place = require("fumo.interaction").place
		local prev = p.col
		p.until_ms = vim.uv.now() + 200
		place(p, x, 20, 28, 14, 1, 30000)
		p.until_ms = nil
		p.nextWalk = 0
		local resumed = place(p, x, 20, 28, 14, 1, 30000)
		assert(math.abs(resumed - prev) <= 1)
	end
	f.stop()
end
print("Pet, drag, splits, resize and walking passed")
