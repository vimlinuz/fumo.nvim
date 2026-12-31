-- The atlas extension uses tiles 145–152. Rotate around the neck and
-- progressively lock the shoulders, leaving the seated body stationary.
local M = {}
function M.source(x, y, step, name)
	local weight = math.max(0, math.min(1, (140 - y) / 28))
	local angle = math.rad(step * (name == "cirno" and 1 or -1)) * weight * weight * (3 - 2 * weight)
	local c, s = math.cos(angle), math.sin(angle)
	return 96 + (x - 96) * c + (y - 124) * s, 124 - (x - 96) * s + (y - 124) * c
end
function M.pixels(sprite, step, name)
	local w, h = sprite.width, sprite.height * 2
	local src = sprite.frames[1]
	local pixels = {}
	for y = 0, h - 1 do
		for x = 0, w - 1 do
			local sx, sy = M.source((x + 0.5) * 192 / w, (y + 0.5) * 192 / h, step, name)
			local i = math.floor(sy * h / 192) * w + math.floor(sx * w / 192) + 1
			pixels[#pixels + 1] = sx >= 0 and sy >= 0 and sx < 192 and sy < 192 and src:sub(i, i) or "."
		end
	end
	return table.concat(pixels)
end
return M
