-- Explicit, single-TUI protocols. Repaint the old reservation on movement
-- because these terminals have no Kitty-style placement IDs.
local M = {}
local api = vim.api
local function channel(kind)
	local env = vim.env
	local uis = api.nvim_list_uis()
	if
		not api.nvim_ui_send
		or #uis ~= 1
		or not uis[1].stdout_tty
		or vim.g.neovide
		or env.SSH_CONNECTION
		or env.TMUX
		or env.STY
	then
		return
	end
	local term = uis[1].term_name or ""
	if kind == "sixel" and (term == "foot" or term == "foot-extra") then
		return uis[1].chan
	end
	if kind == "iterm2" and env.TERM_PROGRAM == "iTerm.app" and term:match("^xterm") then
		return uis[1].chan
	end
end
local function rgb(hex)
	return tonumber(hex:sub(2, 3), 16), tonumber(hex:sub(4, 5), 16), tonumber(hex:sub(6, 7), 16)
end
function M.sixel(pixels, palette, scale, rows)
	local out = { '\27P0;1;0q"1;1;' .. 64 * scale .. ";" .. rows * scale }
	local ids = {}
	for key, hex in pairs(palette) do
		local r, g, b = rgb(hex)
		local id = "#" .. #out
		ids[key] = id
		out[#out + 1] = ("%s;2;%d;%d;%d"):format(id, r * 100 / 255, g * 100 / 255, b * 100 / 255)
	end
	for y = 0, rows * scale - 1, 6 do
		local bands = {}
		for dy = 0, 5 do
			local start = math.floor((y + dy) / scale) * 64
			for x = 1, 64 do
				local k = y + dy >= rows * scale and "." or pixels:sub(start + x, start + x)
				local band = bands[k] or {}
				bands[k] = band
				band[x] = (band[x] or 0) + 2 ^ dy
			end
		end
		for k, band in pairs(bands) do
			out[#out + 1] = ids[k]
			for x = 1, 64 do
				out[#out + 1] = string.char(63 + (band[x] or 0)):rep(scale)
			end
			out[#out + 1] = "$"
		end
		if y + 6 < rows * scale then
			out[#out + 1] = "-"
		end
	end
	return table.concat(out) .. "\27\\"
end
-- A small indexed PNG, using one uncompressed DEFLATE block.
local bit = require("bit")
local function be(n)
	return string.char(
		bit.band(bit.rshift(n, 24), 255),
		bit.band(bit.rshift(n, 16), 255),
		bit.band(bit.rshift(n, 8), 255),
		bit.band(n, 255)
	)
end
local function chunk(kind, data)
	local s = kind .. data
	local crc = -1
	for i = 1, #s do
		crc = bit.bxor(crc, s:byte(i))
		for _ = 1, 8 do
			crc = bit.bxor(bit.rshift(crc, 1), bit.band(crc, 1) == 1 and 0xedb88320 or 0)
		end
	end
	return be(#data) .. s .. be(bit.bnot(crc))
end
function M.png(pixels, palette, rows)
	local colors, lookup = {}, {}
	for k, v in pairs(palette) do
		lookup[k] = string.char(#colors)
		colors[#colors + 1] = string.char(rgb(v))
	end
	local lines = {}
	for i = 1, rows do
		lines[i] = "\0" .. pixels:sub((i - 1) * 64 + 1, i * 64):gsub(".", lookup)
	end
	local raw = table.concat(lines)
	local a, b = 1, 0
	for i = 1, #raw do
		a = (a + raw:byte(i)) % 65521
		b = (b + a) % 65521
	end
	local n = #raw
	local z = "\120\001\001"
		.. string.char(n % 256, math.floor(n / 256), 255 - n % 256, 255 - math.floor(n / 256))
		.. raw
		.. be(b * 65536 + a)
	return "\137PNG\r\n\26\n"
		.. chunk("IHDR", be(64) .. be(rows) .. "\8\3\0\0\0")
		.. chunk("PLTE", table.concat(colors))
		.. chunk("IDAT", z)
		.. chunk("IEND", "")
end
function M.open(kind, name)
	local chan = channel(kind)
	if not chan then
		return
	end
	local sprite = require("fumo.atlas").load(name, "hd")
	sprite.character = name
	-- Keep the reservation in the Neovim grid. Erasing terminal cells
	-- directly leaves the TUI unaware that the text needs to be restored.
	local win, area, alternate
	local function reserved()
		return win and api.nvim_win_is_valid(win) and api.nvim_win_get_tabpage(win) == api.nvim_get_current_tabpage()
	end
	local function clear()
		if win and api.nvim_win_is_valid(win) then
			api.nvim_win_close(win, true)
		end
		win, area = nil, nil
	end
	local function draw(frame, row, col, width, height, full)
		if channel(kind) ~= chan then
			clear()
			return
		end
		local pos = ("\27[%d;%dH"):format(row + 1, col + 1)
		local bounds = table.concat({ row, col, width, height }, ":")
		local config = { relative = "editor", row = row, col = col, width = width, height = height }
		if not reserved() then
			clear()
			local buf = api.nvim_create_buf(false, true)
			vim.bo[buf].bufhidden = "wipe"
			config.style = "minimal"
			config.focusable = false
			config.noautocmd = true
			win = api.nvim_open_win(buf, false, config)
			vim.wo[win].winhighlight = "NormalFloat:Normal,EndOfBuffer:Normal"
		elseif bounds ~= area then
			api.nvim_win_set_config(win, config)
		end
		if area ~= bounds then
			-- Distinguish reserved blank cells from real spaces, including an empty
			-- buffer. Alternate on moves to invalidate the overlapping area too.
			alternate = not alternate
			local line = string.rep(alternate and "\194\160" or "\226\128\130", width)
			api.nvim_buf_set_lines(api.nvim_win_get_buf(win), 0, -1, false, vim.fn["repeat"]({ line }, height))
			area = bounds
			api.nvim__redraw({ flush = true })
		end
		local pixels = require("fumo.render").pixels(sprite, frame)
		local bg = api.nvim_get_hl(0, { name = "Normal", link = false }).bg
			or (vim.o.background == "dark" and 0 or 0xffffff)
		sprite.palette["."] = ("#%06x"):format(bg)
		local rows = math.floor(64 * height / full)
		local body
		if kind == "sixel" then
			body = M.sixel(pixels, sprite.palette, math.max(1, math.min(3, math.floor(width / 12))), rows)
		else
			body = ("\27]1337;File=inline=1;width=%d;height=%d;preserveAspectRatio=0;doNotMoveCursor=1:"):format(
				width,
				height
			) .. vim.base64.encode(M.png(pixels, sprite.palette, rows)) .. "\7"
		end
		api.nvim_ui_send("\27" .. "7" .. pos .. body .. "\27" .. "8")
	end
	return { name = kind, draw = draw, clear = clear, indexed = true, valid = reserved }
end
return M
