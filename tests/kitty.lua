vim.opt.rtp:prepend(".")
local api = vim.api
local kitty = require("fumo.kitty")
local sent = {}
api.nvim_ui_send = function(data)
	table.insert(sent, data)
end
api.nvim_list_uis = function()
	return { { chan = 1, stdout_tty = true, term_name = "xterm-kitty" } }
end
vim.env.KITTY_PID = tostring(vim.uv.os_getppid())
vim.env.KITTY_WINDOW_ID = "1"
vim.env.STY = nil
vim.env.SSH_CONNECTION = nil
vim.env.TMUX = nil
api.nvim_get_proc = function()
	return { name = "other", ppid = 1 }
end
assert(not kitty.open("cirno"))
api.nvim_get_proc = function()
	return { name = "kitty", ppid = 1 }
end
for _, key in ipairs({ "TMUX", "STY", "SSH_CONNECTION" }) do
	vim.env[key] = "unsupported"
	assert(not kitty.open("cirno"))
	vim.env[key] = nil
end
vim.g.neovide = true
assert(not kitty.open("cirno") and #sent == 0)
vim.g.neovide = nil
local client = assert(kitty.open("cirno"))
client.draw(1, 5, 10, 24, 12)
client.draw(144, 5, 10, 24, 12)
client.draw(1, 8, 10, 24, 9, 12)
client.draw(152, 5, 10, 24, 12)
client.clear()
assert(#sent == 5)
assert(sent[1]:find("a=t,t=f,f=100", 1, true))
assert(sent[2]:find("x=2880,y=1536,w=192,h=192,c=24,r=12", 1, true))
assert(not sent[2]:find("a=t", 1, true))
assert(sent[3]:find("w=192,h=144,c=24,r=9", 1, true))
assert(sent[4]:find("x=1344,y=1728,w=192,h=192", 1, true))
assert(sent[5]:find("a=d,d=I", 1, true))
print("Kitty guards, placement and cleanup passed")

-- A second UI can attach between opening the client and its first draw.
local single = api.nvim_list_uis
api.nvim_list_uis = function()
	return { single()[1], { chan = 2 } }
end
client.draw(1, 5, 10, 24, 12)
assert(#sent == 5 and not client.valid())
api.nvim_list_uis = single
client.draw(1, 5, 10, 24, 12)
assert(client.valid() and sent[6]:find("a=t,t=f,f=100", 1, true))
client.clear()
assert(#sent == 7 and not client.valid())
