-- Resample the neutral tile at source resolution. Premultiplied alpha keeps
-- the edges of the hair and ribbon clean on light and dark backgrounds.
local tilt = dofile("lua/fumo/tilt.lua")
return function(rgba, name)
	local function sample(offset, x, y)
		local left, top = math.floor(x), math.floor(y)
		local r, g, b, a = 0, 0, 0, 0
		for v = top, top + 1 do
			for u = left, left + 1 do
				if u >= 0 and v >= 0 and u < 192 and v < 192 then
					local i = 4 * (v * 3072 + offset + u)
					local red, green, blue, alpha = rgba:byte(i + 1, i + 4)
					local weight = alpha * (1 - math.abs(x - u)) * (1 - math.abs(y - v))
					r, g, b, a = r + weight * red, g + weight * green, b + weight * blue, a + weight
				end
			end
		end
		if a < 0.5 then
			return "\0\0\0\0"
		end
		return string.char(
			math.floor(r / a + 0.5),
			math.floor(g / a + 0.5),
			math.floor(b / a + 0.5),
			math.floor(a + 0.5)
		)
	end
	local pose = dofile("scripts/layers.lua")(name, sample)
	local strip = {}
	local details = dofile("lua/fumo/details.lua")
	local swatch = {
		page = string.char(255, 255, 255, 255),
		edge = string.char(97, 86, 121, 255),
		fold = string.char(212, 207, 225, 255),
	}
	local extra = dofile("scripts/poses.lua")
	for row = 0, 11 do
		local layers = {}
		for col = 1, 16 do
			if row >= 5 then
				layers[col] = extra(name, sample, (row - 5) * 16 + col)
			elseif row == 4 and col > 8 then
				layers[col] = pose(0, col - 8)
			elseif row >= 3 then
				local frame = 144 + 16 * row + col
				local tile, map = details.pose(name, math.min(frame, 216))
				local offset = ((tile - 1) % 16 + math.floor((tile - 1) / 16) * 3072) * 192
				layers[col] = function(x, y)
					local u, v, color = map(x, y)
					return swatch[color] or sample(offset, u, v)
				end
			else
				layers[col] = pose(row == 0 and col or (row - 1) * 16 + col + 8)
			end
		end
		for y = 0, 191 do
			local line = {}
			for col = 1, 16 do
				for x = 0, 191 do
					if row == 0 and col > 8 then
						line[#line + 1] = sample(11 * 192, tilt.source(x, y, col, name))
					else
						line[#line + 1] = layers[col](x, y)
					end
				end
			end
			strip[#strip + 1] = table.concat(line)
		end
	end
	return table.concat(strip)
end
