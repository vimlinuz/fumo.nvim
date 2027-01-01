local api = vim.api
local anim = require("fumo.animation")
local M = {}
function M.attach(p)
	local cursor = api.nvim_win_get_cursor(0)
	local function on(event, callback)
		api.nvim_create_autocmd(event, { group = p.group, callback = callback })
	end
	local function play(name)
		anim.play(p, name, vim.uv.now())
	end
	on("CursorMoved", function()
		local next_pos = api.nvim_win_get_cursor(0)
		if next_pos[1] ~= cursor[1] or next_pos[2] ~= cursor[2] then
			local axis = next_pos[1] == cursor[1] and 2 or 1
			if not p.until_ms or vim.uv.now() >= p.until_ms or p.action == "left" or p.action == "right" then
				play(next_pos[axis] > cursor[axis] and "right" or "left")
			end
			p.lookUntil = vim.uv.now() + 1950
			cursor = next_pos
		end
	end)
	on({ "InsertLeave", "FocusLost", "CmdlineEnter", "CursorMoved", "InsertEnter", "BufEnter" }, function()
		p.tiltAt = nil
	end)
	on("CursorMovedI", function()
		-- Ignore the cursor advance caused by insertion itself.
		if not p.typed or vim.uv.now() - p.typed > 120 then
			p.tiltAt = nil
		end
	end)
	if p.peek and p.motion == "normal" then
		on({ "FocusGained", "VimResume" }, function()
			local now = vim.uv.now()
			if p.returned and now - p.returned < 650 then
				return
			end
			p.dip = p.visible and p.visible > math.ceil(p.sprite.height * 0.73)
			p.active, p.returned, p.tiltAt = now, now, nil
			if p.action == "sleep" then
				p.action, p.until_ms = nil, nil
			end
		end)
	end
	on("TextYankPost", function()
		if vim.fn.eval("v:event.operator") == "y" then
			play("yank")
		end
	end)
	local seq, lastUndo = vim.fn.changenr(), nil
	on("BufEnter", function()
		seq, lastUndo = vim.fn.changenr(), nil
	end)
	on({ "TextChanged", "TextChangedI" }, function()
		local current = vim.fn.changenr()
		local now = vim.uv.now()
		if current < seq then
			if lastUndo and now - lastUndo <= 1400 then
				play("error")
			end
			lastUndo = now
		elseif current > seq then
			lastUndo = nil
		end
		seq = current
	end)
	on("InsertCharPre", function()
		play("type")
	end)
	on("BufWritePost", function()
		play("save")
	end)
	-- Compare all publishers together, including unchanged namespaces.
	local errors = {}
	local foreground = api.nvim_get_current_buf()
	on("BufEnter", function(ev)
		foreground = ev.buf
	end)
	local function snapshot(buf)
		local added, current = false, {}
		for _, d in ipairs(vim.diagnostic.get(buf, { severity = vim.diagnostic.severity.ERROR })) do
			local key = vim.json.encode({ d.lnum, d.col, d.message, tostring(d.code or ""), d.source or "" })
			current[key] = true
			if not (errors[buf] and errors[buf][key]) then
				added = true
			end
		end
		errors[buf] = current
		return added
	end
	for _, buf in ipairs(api.nvim_list_bufs()) do
		if api.nvim_buf_is_loaded(buf) then
			snapshot(buf)
		end
	end
	on("BufWipeout", function(ev)
		errors[ev.buf] = nil
	end)
	on("DiagnosticChanged", function(ev)
		if snapshot(ev.buf) and ev.buf == foreground then
			play("error")
		end
	end)
	on({ "CmdlineEnter", "CmdlineChanged" }, function(ev)
		if ev.match == "/" or ev.match == "?" then
			play("search")
		end
	end)
end
return M
