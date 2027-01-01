local api = vim.api
local M = {}

local function clamp(x, limit)
	return math.min(limit, math.max(1, x))
end
function M.attach(p, opts)
	local ns = api.nvim_create_namespace(p.leader and "fumo.peer.mouse" or "fumo.mouse")
	p.walk = opts.walk
	p.avoid = opts.avoid_code
	p.nextWalk = p.active + 9500
	if p.avoid then
		api.nvim_create_autocmd(
			{ "WinScrolled", "WinResized", "WinEnter", "BufEnter", "TextChanged", "TextChangedI", "VimResized" },
			{
				group = p.group,
				callback = function()
					p.dirty = true
				end,
			}
		)
	end
	if not opts.interactive or vim.fn.has("nvim-0.11") == 0 then
		return
	end
	local press, drag, release = vim.keycode("<LeftMouse>"), vim.keycode("<LeftDrag>"), vim.keycode("<LeftRelease>")
	local multi = {}
	if p.blush.enabled then
		for count = 2, 4 do
			for _, button in ipairs({ "LeftMouse", "LeftRelease", "LeftDrag" }) do
				multi[vim.keycode("<" .. count .. "-" .. button .. ">")] = vim.keycode("<" .. button .. ">")
			end
		end
	end
	-- on_key sees the result of mappings. Never install or replace a mapping.
	vim.on_key(function(key, typed)
		if typed ~= key then
			return
		end
		key = multi[key] or key
		if (key ~= press and key ~= drag and key ~= release) or vim.fn.mode() ~= "n" then
			return
		end
		local mouse = vim.fn.getmousepos()
		local x, y = mouse.screencol - 1, mouse.screenrow - 1
		if key == press then
			p.grab = nil
			if not p.shown then
				return
			end
			local u, v = (x - p.col + 0.5) / p.sprite.width, (y - p.row + 0.5) / p.sprite.height
			if v < 0.16 or v > 0.94 or y >= p.row + p.height or math.abs(u - 0.5) > (v < 0.64 and 0.29 or 0.23) then
				return
			end
			if (p.leader or p).wake then
				(p.leader or p).wake()
			end
			p.grab = { x = x - p.col, y = y - p.row }
		elseif not p.grab then
			return
		elseif key == drag then
			p.grab.moved = true
			local lead = p.leader or p
			lead.pin = { x = x - p.grab.x - (p.peer and p.sprite.width or 0), y = y - p.grab.y }
			p.walking = nil
		elseif key == release then
			if not p.grab.moved then
				require("fumo.ambient").pet(p, vim.uv.now())
			end
			p.grab = nil
		end
		return ""
	end, ns)
	p.detach = function()
		vim.on_key(nil, ns)
	end
end
-- Cache line extents until a layout or text event. No buffer text is copied.
local function extents(p)
	local spans = {}
	for _, win in ipairs(api.nvim_tabpage_list_wins(0)) do
		if api.nvim_win_get_config(win).relative == "" then
			local info = vim.fn.getwininfo(win)[1]
			local left = info.wincol - 1 + info.textoff
			for line = info.topline, math.min(info.botline, info.topline + 2 * vim.o.lines) do
				local pos = vim.fn.screenpos(win, line, 2147483647)
				if pos.row > 0 and pos.col > left + 1 then
					spans[#spans + 1] = { pos.row - 1, left, pos.col - 1 }
				end
			end
		end
	end
	p.spans, p.dirty = spans, false
end
function M.place(p, limit, bottom, w, h, pose, sleep, initial)
	local x, y = initial or limit, bottom
	if p.pin then
		return clamp(p.pin.x, limit), clamp(p.pin.y, bottom), pose
	end
	local now = vim.uv.now()
	if p.walk and p.motion == "normal" and limit > 4 then
		if now - p.active >= sleep or (p.until_ms and now < p.until_ms) or p.tiltAt then
			p.walking = nil
			p.nextWalk = now + 9500
		elseif now >= p.nextWalk then
			local duration = math.max(2400, limit * 36)
			if not p.walking or p.duration ~= duration then
				-- Resume from the last fraction after an interruption or resize.
				local progress = p.progress or 1
				p.walking = now - duration * (p.left and progress or 1 - progress)
				p.duration = duration
			end
			local t = math.min(1, (now - p.walking) / duration)
			p.progress = p.left and t or 1 - t
			pose = (p.left and 17 or 33) + math.floor((now - p.walking) / 80) % 16
			if t >= 1 then
				p.walking = nil
				p.left = not p.left
				p.nextWalk = now + 9500
			end
		end
		x = 1 + math.floor((limit - 1) * (p.progress or 1) + 0.5)
	end
	if p.avoid then
		if not p.spans or p.dirty or p.limit ~= limit or p.lines ~= vim.o.lines then
			extents(p)
			p.limit, p.lines = limit, vim.o.lines
		end
		local function score(col, row)
			local cost = 0
			for _, v in ipairs(p.spans) do
				if v[1] >= row and v[1] < row + h then
					cost = cost + math.max(0, math.min(col + w, v[3]) - math.max(col, v[2]))
				end
			end
			return cost
		end
		local best = score(x, y)
		if best > 0 then
			for _, corner in ipairs({ { limit, bottom }, { 1, bottom }, { limit, 1 }, { 1, 1 } }) do
				local cost = score(unpack(corner))
				if cost < best then
					best, x, y = cost, corner[1], corner[2]
				end
			end
		end
	end
	return x, y, pose
end
return M
