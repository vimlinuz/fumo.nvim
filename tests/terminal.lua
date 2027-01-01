vim.opt.rtp:prepend(".")
local t = require("fumo.terminal")
local api = vim.api
local sent = {}
api.nvim_ui_send = function(s)
	sent[#sent + 1] = s
end
local ui = { term_name = "foot", stdout_tty = true, chan = 1 }
api.nvim_list_uis = function()
	return { ui }
end
vim.env.SSH_CONNECTION = nil
vim.env.TMUX = nil
vim.env.STY = nil
for _, kind in ipairs({ "sixel", "iterm2" }) do
	ui.term_name = kind == "sixel" and "foot" or "xterm-256color"
	vim.env.TERM_PROGRAM = "iTerm.app"
	vim.env.TMUX = "test"
	assert(not t.open(kind, "cirno"))
	vim.env.TMUX = nil
	vim.g.neovide = true
	assert(not t.open(kind, "cirno"))
	vim.g.neovide = nil
	local client = assert(t.open(kind, "reimu"))
	for _, frame in ipairs({ 1, 144, 152, 193, 214, 332 }) do
		client.draw(frame, 3, 4, 28, 14, 14)
		assert(sent[#sent]:find(kind == "sixel" and "\27P0;1;0q" or "1337;File=", 1, true))
	end
	if kind == "iterm2" then
		local b64 = sent[#sent]:match("Cursor=1:(.-)\7")
		local png = vim.base64.decode(b64)
		local path = vim.fn.tempname()
		local file = assert(io.open(path, "wb"))
		file:write(png)
		file:close()
		local r = vim.system({ "magick", path, "-depth", "8", "rgba:-" }):wait()
		vim.fn.delete(path)
		assert(r.code == 0 and #r.stdout == 64 * 64 * 4, r.stderr)
	end
	client.clear()
	assert(#api.nvim_list_wins() == 1)
end
print("Sixel bands, iTerm PNG and cleanup passed")
local f = require("fumo")
ui.term_name = "unknown"
f.setup({ renderer = "sixel" })
assert(f.status().renderer == "blocks")
ui.term_name = "foot"
f.setup({ renderer = "sixel", duo = { enabled = true } })
assert(f.status().renderer == "blocks")
local win = api.nvim_get_current_win()
for _, character in ipairs({ "cirno", "reimu" }) do
	f.setup({ renderer = "sixel", character = character })
	assert(f.status().renderer == "sixel")
	f.play("tilt")
	vim.wait(140)
	assert(api.nvim_get_current_win() == win)
	f.stop()
	assert(#api.nvim_list_wins() == 1)
end

-- A static frame still needs a new reservation on tab changes and :only.
f.setup({ renderer = "sixel", motion = "off" })
local function reserved()
	return #api.nvim_tabpage_list_wins(0) == 2
end
assert(reserved())
vim.cmd.tabnew()
assert(vim.wait(600, reserved))
for _, id in ipairs(api.nvim_tabpage_list_wins(0)) do
	if api.nvim_win_get_config(id).relative ~= "" then
		api.nvim_win_close(id, true)
	end
end
assert(vim.wait(600, reserved))
f.stop()
assert(#api.nvim_list_wins() == 2)
