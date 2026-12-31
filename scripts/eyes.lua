-- Use the source iris color to find paired eyes, excluding the bow and skirt.
-- When an eyelid closes the pair disappears, leaving the sampled stitch intact.
local function eyes(rgba, origin, name, pixels, nearest)
	local found = {}
	for side = 1, 2 do
		local best, score = nil, 0
		for y = 82, 118, 3 do
			for x = side == 1 and 63 or 98, side == 1 and 94 or 131, 3 do
				local count = 0
				for v = -4, 4, 2 do
					for u = -4, 4, 2 do
						local i = origin + 4 * ((y + v) * 3072 + x + u)
						local r, g, b, a = rgba:byte(i + 1, i + 4)
						if
							a > 220
							and (
								(name == "cirno" and b > 82 and b > g + 38 and r < 30)
								or (name == "reimu" and r > 90 and r < 205 and g < 22 and b < 65)
							)
						then
							count = count + 1
						end
					end
				end
				if count > score then
					best, score = { x = x, y = y }, count
				end
			end
		end
		if score < 12 then
			return
		end
		found[side] = best
	end
	local left, right = found[1], found[2]
	if math.abs(left.y - right.y) > 6 or right.x - left.x < 19 or right.x - left.x > 37 then
		return
	end
	local y = math.floor(((left.y + right.y) / 2 + 2) / 7)
	for _, eye in ipairs(found) do
		local x = math.floor((eye.x + 2) / 7 + 0.5)
		local index = 28 * y + x
		pixels[index - 28] = nearest(243, 239, 255)
		pixels[index - 27] = nearest(26, 21, 34)
		pixels[index] = nearest(28, 21, 33)
		pixels[index + 1] = name == "cirno" and nearest(20, 72, 151) or nearest(176, 8, 44)
	end
end
return eyes
