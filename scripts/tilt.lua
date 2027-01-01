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
	local strip = {}
	for y = 0, 191 do
		local row = {}
		for step = 1, 16 do
			for x = 0, 191 do
				row[#row + 1] = sample(step > 8 and 11 * 192 or 0, tilt.source(x, y, step, name))
			end
		end
		strip[#strip + 1] = table.concat(row)
	end
	return table.concat(strip)
end
