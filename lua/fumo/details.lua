-- Map additional poses to the uploaded tiles. The folded blank page uses
-- only three swatches from the plush palette and never contains editor text.
local M = {}
function M.pose(name, frame)
	if frame <= 200 then
		local i = frame - 193
		local dx = ({ -1, 0, 1, -1, 1, -1, 0, 1 })[i + 1]
		local dy = i < 3 and -1 or i >= 5 and 1 or 0
		local blue = name == "cirno"
		return 1,
			function(x, y)
				local eye = x < 96 and (blue and 86 or 81) or (blue and 112 or 111)
				local weight = math.min(1, math.max(0, (11 - math.abs(x - eye)) / 5))
					* math.min(1, math.max(0, (10 - math.abs(y - (blue and 107 or 103))) / 5))
				return x - dx * 2.4 * weight, y - dy * 1.7 * weight
			end
	end
	local step = frame - 201
	local t = math.min(1, step / 6)
	local center = 165 - 48 * t * (2 - t)
	local top = 114 + 24 * math.max(0, (step - 9) / 6) - 8 * math.sin(t * math.pi)
	local scale = math.min(1, (step + 1) / 3, (16 - step) / 5)
	return 49 + step,
		function(x, y)
			local u, v = (x - center) / scale, (y - top) / scale
			if math.abs(u) <= 15 and v >= 0 and v <= 34 and u - v <= 8 then
				if u > 8 and v < 7 then
					return x, y, "fold"
				end
				if math.abs(u) > 13 or v < 2 or v > 32 or u - v > 6 then
					return x, y, "edge"
				end
				return x, y, "page"
			end
			return x, y
		end
end
function M.pixels(sprite, frame)
	local tile, map = M.pose(sprite.character, frame)
	local w, h = sprite.width, sprite.height * 2
	local pixels = {}
	local keys = { page = "i", edge = "d", fold = "g" }
	for y = 0, h - 1 do
		for x = 0, w - 1 do
			local u, v, color = map((x + 0.5) * 192 / w, (y + 0.5) * 192 / h)
			local i = math.floor(v * h / 192) * w + math.floor(u * w / 192) + 1
			pixels[#pixels + 1] = keys[color] or sprite.frames[tile]:sub(i, i)
		end
	end
	return table.concat(pixels)
end
return M
