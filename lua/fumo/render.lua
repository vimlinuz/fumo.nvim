local api = vim.api
local ns = api.nvim_create_namespace("fumo.frames")
local M = {}
function M.pixels(sprite, frame)
	local pixels
	if frame > 224 then
		sprite.poses = sprite.poses or require("fumo.atlas").poses(sprite.character, sprite.width)
		pixels = sprite.poses[frame - 224]
	elseif frame > 144 then
		sprite.tilts = sprite.tilts or {}
		pixels = sprite.tilts[frame]
			or (
				frame >= 193 and require("fumo.details").pixels(sprite, frame)
				or require("fumo.tilt").pixels(sprite, frame - 144, sprite.character)
			)
		sprite.tilts[frame] = pixels
	else
		pixels = sprite.frames[frame]
	end
	return pixels
end
-- Cache color pairs per selection. Reuse the same extmark IDs across frames
-- so a redraw never sees an empty buffer between poses.
function M.draw(buf, sprite, frame)
	if not sprite.groups then
		sprite.background = api.nvim_get_hl(0, { name = "Normal", link = false }).bg
	end
	local groups = sprite.groups or {}
	sprite.groups = groups
	local pixels = M.pixels(sprite, frame)
	local previous = sprite.previous
	if not previous or sprite.buffer ~= buf or sprite.cacheGroups ~= groups then
		previous = {}
	end
	sprite.buffer = buf
	sprite.cacheGroups = groups
	sprite.previous = previous
	sprite.rows = sprite.rows or {}
	local function group(a, b)
		local key = a .. b
		if not groups[key] then
			local fg, bg = sprite.palette[a], sprite.palette[b]
			local name = string.format("FumoPair%s_%s", fg and fg:sub(2) or "X", bg and bg:sub(2) or "X")
			api.nvim_set_hl(0, name, { fg = fg or bg, bg = fg and bg or sprite.background })
			groups[key] = name
		end
		return groups[key]
	end
	if api.nvim_buf_line_count(buf) ~= sprite.height then
		local lines = {}
		for i = 1, sprite.height do
			lines[i] = ""
		end
		api.nvim_buf_set_lines(buf, 0, -1, false, lines)
	end
	for y = 1, sprite.height do
		local chunks = {}
		local offset = (y - 1) * 2 * sprite.width
		local pair = pixels:sub(offset + 1, offset + 2 * sprite.width)
		if previous[y] ~= pair then
			previous[y] = pair
			for x = 1, sprite.width do
				local i = offset + x
				local a = pixels:sub(i, i)
				local b = pixels:sub(i + sprite.width, i + sprite.width)
				local glyph = a ~= "." and "▀" or b ~= "." and "▄" or " "
				local hl = glyph ~= " " and group(a, b) or "Normal"
				local last = chunks[#chunks]
				if last and last[2] == hl then
					last[1] = last[1] .. glyph
				else
					chunks[#chunks + 1] = { glyph, hl }
				end
			end
			api.nvim_buf_set_extmark(buf, ns, y - 1, 0, { id = y, virt_text = chunks, virt_text_pos = "overlay" })
			sprite.rows[y] = chunks
		end
	end
end
return M
