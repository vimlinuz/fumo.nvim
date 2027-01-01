vim.opt.rtp:prepend(".")
local f = require("fumo")
local api = vim.api
local e = require("fumo.events")
local original, p = e.attach
e.attach = function(state)
	p = state
	original(p)
end
local uis = api.nvim_list_uis
api.nvim_list_uis = function()
	return { {} }
end
for i, name in ipairs({ "cirno", "reimu" }) do
	vim.cmd("enew!")
	f.setup({ character = name })
	assert((p.action == "wave") == (i == 1))
	vim.cmd("normal! yy")
	assert(p.action == "yank")
	assert(vim.wait(500, function()
		return p.pose >= 201
	end))
	vim.cmd("normal! dd")
	vim.cmd.FumoPlay("idle")
	for _ = 1, 2 do
		vim.cmd("normal! ohello")
		vim.cmd("let &ul=&ul")
		api.nvim_exec_autocmds("TextChanged", {})
	end
	for _ = 1, 2 do
		vim.cmd("silent undo")
		api.nvim_exec_autocmds("TextChanged", {})
	end
	assert(p.action == "error", p.action)
	vim.cmd.FumoPlay("glance")
	assert(vim.wait(500, function()
		return p.pose == 196
	end))
	f.stop()
end
api.nvim_list_uis = uis
print("Greeting, yank, undo and glance passed")
