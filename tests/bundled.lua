vim.opt.rtp:prepend(".")
local api = vim.api
local fumo = require("fumo")
local original = api.nvim_get_current_win()
local function float()
	for _, win in ipairs(api.nvim_list_wins()) do
		if win ~= original then
			return win
		end
	end
end
local function verify(width, height)
	assert(api.nvim_get_current_win() == original)
	local win = float()
	local cfg = api.nvim_win_get_config(win)
	assert(cfg.width == (width or 28) and cfg.height == (height or 14) and not cfg.focusable)
	local buf = api.nvim_win_get_buf(win)
	local marks = api.nvim_buf_get_extmarks(buf, -1, 0, -1, { details = true })
	assert(#marks == (height or 14))
	return vim.inspect(marks)
end
vim.notify = function(msg)
	error(msg)
end
vim.o.columns = 44
vim.o.lines = 22
fumo.setup()
local first = verify()
vim.cmd.FumoCharacter("reimu")
assert(first ~= verify())
vim.cmd.FumoCharacter("cirno")
assert(first == verify())
vim.o.lines = 16
assert(vim.wait(400, function()
	return not float()
end))
vim.o.lines = 30
assert(vim.wait(400, float))
verify()
fumo.setup({ size = "full" })
verify(38, 19)
assert(not pcall(fumo.setup, { size = "unknown" }))
fumo.stop()
assert(not float())
print("Bundled characters passed")
