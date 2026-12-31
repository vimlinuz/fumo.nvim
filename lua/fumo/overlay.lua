-- Draw only occupied spans directly over text. Neovide gives every floating
-- grid a shadow and blurs its transparent cells, even at winblend=100.
local api = vim.api
local ns = api.nvim_create_namespace("fumo.overlay")
local M = {}
function M.clear(p)
	if p.overlay and api.nvim_buf_is_valid(p.overlay.buf) then
		api.nvim_buf_clear_namespace(p.overlay.buf, ns, 0, -1)
	end
	p.overlay = nil
end
local function spans(buf, line, col, chunks)
	local run = {}
	local function flush()
		if #run > 0 then
			api.nvim_buf_set_extmark(buf, ns, line - 1, 0, { virt_text_win_col = col, virt_text = run, priority = 150 })
			run = {}
		end
	end
	local x = col
	for _, chunk in ipairs(chunks) do
		if chunk[2] == "Normal" then
			flush()
			x = x + #chunk[1]
		else
			if #run == 0 then
				col = x
			end
			run[#run + 1] = chunk
			x = x + #chunk[1] / 3
		end
	end
	flush()
end
function M.show(p, row, col, h)
	local win = api.nvim_get_current_win()
	local buf = api.nvim_get_current_buf()
	local info = vim.fn.getwininfo(win)[1]
	local left = col - info.wincol + 1 - info.textoff
	local top = row - info.winrow + 1
	local w = p.sprite.width
	if
		left < 0
		or left + w > info.width - info.textoff
		or top < 0
		or top + h > info.height
		or #vim.fn.win_findbuf(buf) > 1
		or api.nvim_win_get_config(win).relative ~= ""
	then
		return false
	end
	local tick = api.nvim_buf_get_changedtick(buf)
	local prev = p.overlay
	if
		prev
		and prev.win == win
		and prev.buf == buf
		and prev.topline == info.topline
		and prev.tick == tick
		and prev.pose == p.pose
		and prev.top == top
		and prev.height == h
		and prev.left == left
		and prev.bottom == info.botline
	then
		return true
	end
	-- Reject wrapped or folded regions where row placement is ambiguous.
	local last = vim.fn.screenpos(win, info.botline, 1)
	if last.row ~= info.winrow + info.botline - info.topline then
		return false
	end
	M.clear(p)
	local extra = {}
	for i, chunks in ipairs(p.sprite.rows) do
		if i > h then
			break
		end
		local line = info.topline + top + i - 1
		if line <= info.botline then
			spans(buf, line, left, chunks)
		else
			while #extra < line - info.botline - 1 do
				extra[#extra + 1] = { { " " } }
			end
			local tail = { { string.rep(" ", left) } }
			vim.list_extend(tail, chunks)
			extra[#extra + 1] = tail
		end
	end
	if #extra > 0 then
		api.nvim_buf_set_extmark(buf, ns, info.botline - 1, 0, { virt_lines = extra })
	end
	p.overlay = {
		height = h,
		win = win,
		buf = buf,
		tick = tick,
		topline = info.topline,
		bottom = info.botline,
		pose = p.pose,
		top = top,
		left = left,
	}
	return true
end
return M
