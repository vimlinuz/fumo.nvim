local api = vim.api
local M = {}
local directory = vim.fn.fnamemodify(debug.getinfo(1, "S").source:sub(2), ":p:h") .. "/assets/"
local function terminal()
	local uis = api.nvim_list_uis()
	local ui = uis[1]
	local env = vim.env
	if
		not api.nvim_ui_send
		or #uis ~= 1
		or not ui.stdout_tty
		or ui.term_name ~= "xterm-kitty"
		or vim.g.neovide
		or env.TMUX
		or env.STY
		or env.SSH_CONNECTION
		or not env.KITTY_WINDOW_ID
	then
		return
	end
	local kitty = tonumber(env.KITTY_PID)
	if not kitty then
		return
	end
	-- Require a local Kitty ancestor, not just an inherited TERM.
	local pid = vim.uv.os_getppid()
	for _ = 1, 6 do
		local proc = api.nvim_get_proc(pid)
		if not proc then
			break
		end
		if pid == kitty and proc.name and proc.name:find("kitty", 1, true) then
			return ui.chan
		end
		pid = proc.ppid
		if not pid or pid <= 1 then
			break
		end
	end
end
local function command(data)
	return "\27_Gq=2," .. data .. "\27\\"
end
function M.open(name)
	local chan = terminal()
	if not chan then
		return
	end
	local path = directory .. name .. "-hd.png"
	if vim.fn.filereadable(path) ~= 1 then
		return
	end
	local id = vim.uv.os_getpid() + (name == "reimu" and 2000000 or 1000000)
	local loaded = false
	local placed = false
	local function send(data)
		local uis = api.nvim_list_uis()
		if #uis == 1 and uis[1].chan == chan and uis[1].stdout_tty then
			api.nvim_ui_send(data)
			return true
		end
		return false
	end
	return {
		valid = function()
			return placed
		end,
		draw = function(frame, row, col, width, height, full_height)
			local load = ""
			if not loaded then
				load = command(("a=t,t=f,f=100,i=%d;%s"):format(id, vim.base64.encode(path)))
			end
			local x = (frame - 1) % 16 * 192
			local y = math.floor((frame - 1) / 16) * 192
			local crop = math.floor(192 * height / (full_height or height) + 0.5)
			local place = ("a=p,i=%d,p=1,x=%d,y=%d,w=192,h=%d,c=%d,r=%d,C=1,z=1"):format(id, x, y, crop, width, height)
			placed =
				send(load .. "\27" .. "7" .. ("\27[%d;%dH"):format(row + 1, col + 1) .. command(place) .. "\27" .. "8")
			loaded = loaded or placed
		end,
		clear = function()
			placed = false
			if loaded and send(command("a=d,d=I,i=" .. id)) then
				loaded = false
			end
		end,
	}
end
return M
