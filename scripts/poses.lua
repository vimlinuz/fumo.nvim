-- Offline inverse mapping in 192px tile coordinates. The two sleeves pivot
-- independently. Composite props between the torso and the fingertips.
local clear = "\0\0\0\0"
local function ink(r, g, b, a)
	return string.char(r, g, b, a or 255)
end
local dark, paper, gold, teal, rose =
	ink(61, 46, 69), ink(255, 244, 214), ink(255, 194, 62), ink(57, 161, 168), ink(251, 125, 131)
local function prop(kind, x, y, t)
	local u, v = x - 96, y - 147 - 46 * (1 - t)
	local w = math.abs(u)
	if kind == "tea" then
		v = v + 19 * t
		if w < 12 - v * 0.17 and v >= 0 and v < 17 then
			if v < 2 or v > 14 or w > 10 - v * 0.17 then
				return dark
			end
			if v < 5 then
				return ink(150, 85, 44)
			end
			return v > 10 and teal or paper
		end
		if math.abs((u - 12) ^ 2 + (v - 8) ^ 2 - 23) < 14 then
			return paper
		end
		if t > 0.6 and v < 0 and v > -15 and math.abs(u - 4 * math.sin(0.45 * v + t * 6)) < 1.4 then
			return ink(255, 255, 255, 185)
		end
	elseif kind == "read" or kind == "draw" then
		local h = v + (kind == "read" and w * 0.23 or -5)
		if kind == "draw" and math.abs(u - 9 + 0.7 * v) < 2 and v > -9 and v < 12 then
			return v > 9 and dark or gold
		end
		if w < 22 and h >= 0 and h < 24 then
			if w > 20 or h > 22 or h < 1 then
				return dark
			end
			if kind == "read" then
				if h < 4 then
					return paper
				end
				if w < 2 or (w > 6 and w < 16 and h > 8 and h < 11) then
					return gold
				end
				return teal
			end
			if h > 5 and h < 19 and math.abs(h - 12 - 4 * math.sin(u * 0.36)) < 1.4 and u < 12 * t then
				return rose
			end
			return paper
		end
	end
end
local function shadow(x, y, lift)
	local d = ((x - 96) / (48 - 13 * lift)) ^ 2 + ((y - 181) / (5.3 - lift)) ^ 2
	if d < 1 then
		return ink(12, 10, 28, math.floor((1 - d) ^ 0.45 * (98 - 61 * lift)))
	end
	return clear
end
local function soft(x)
	return math.max(0, math.min(1, x))
end
local gestures = { "wave", "clap", "stretch", "read", "tea", "draw", "nap" }
local moods = { "smug", "curious", "embarrassed", "sleepy", "excited" }
return function(name, sample, index)
	local blue = name == "cirno"
	local kind = gestures[math.ceil(index / 8)] or moods[math.ceil((index - 56) / 4)]
	local t = kind and (index <= 56 and ((index - 1) % 8 + 1) / 8 or ((index - 1) % 4 + 1) / 4) or 0
	local tile, lift, scale, lag, up = 1, 0, 1, 0, 0
	if index > 76 and index <= 92 then
		local k = index - 77
		tile = 65 + k
		lift = math.sin(math.pi * soft((k - 1) / 12)) ^ 2
		scale = ({ 1, 0.955, 0.94, 1.025, 1.055, 1.035, 1.01, 1, 1, 1.01, 1.04, 1.055, 1, 0.925, 0.975, 1 })[k + 1]
		lag = -4 * math.sin(2 * math.pi * k / 15)
	elseif index > 92 and index <= 108 then
		local a = (index - 93) * 2 * math.pi / 15
		lift = (1 - math.cos(a)) / 2
		up = 18 * lift
		lag = 5 * math.sin(a)
	elseif index > 108 then
		lag = ({ -6, -3, 3, 6 })[index - 108]
	end
	local offset = ((tile - 1) % 16 + math.floor((tile - 1) / 16) * 3072) * 192
	local five = index == 109 and -1 or index == 112 and 1 or nil
	local function arm(x, y, side, angle)
		local cx, cy = 96 + side * (blue and 16 or 19), 134
		local u, v = side * (x - cx), y - cy
		local c, s = math.cos(angle), math.sin(angle)
		local a, b = u * c + v * s, v * c - u * s
		if a < 0 or a > 30 or math.abs(b) > 16 then
			return
		end
		local along, cross = a * 0.94 + b * 0.34, b * 0.94 - a * 0.34
		if blue then
			if ((along - 11) / 14) ^ 2 + (cross / 6.2) ^ 2 > 1 then
				return
			end
		elseif along < 1 or along > 24 or math.abs(cross) > 7 + 0.18 * along then
			return
		end
		local pixel = sample(0, cx + side * a, cy + b)
		if pixel:byte(4) > 80 then
			return pixel
		end
	end
	return function(x, y)
		if five then
			local d = 96 - five * (x - 96)
			if
				math.abs(d - 1) + math.abs(y - 102) < 8
				or (math.abs(y - 102) < 2 and d < 14)
				or (d < 3 and math.abs(y - 102) < 14)
			then
				return gold
			end
			x = x - five * (26 + 6 * soft((y - 70) / 50))
			if (x - 96) * five > 14 and y >= 108 and y < (blue and 149 or 157) then
				local raised = arm(96 + (x - 96) * 0.56, y + 7, five, -0.76)
				if raised then
					return raised
				end
				if (x - 96) * five > 17 and y >= 130 then
					if (x - 96) * five > 18 + (y - 130) * 0.64 then
						return clear
					end
					return sample(0, 96 + five * 10, math.min(156, y + 7))
				end
			end
		end
		local u, v = 96 + (x - 96) * (1 + (scale - 1) * 0.55), 181 + (y + up - 181) / scale
		local fringe = soft(math.max((math.abs(u - 96) - 31) / 30, (72 - v) / 37)) * soft((132 - v) / 24)
		u = u - (lag + ((kind == "wave" or kind == "stretch") and 3 * math.sin(math.pi * t) or 0)) * fringe
		if y >= 174 then
			local px = sample(offset, u, v)
			if px:byte(4) < 120 then
				return shadow(x, y, lift)
			end
		end
		if kind == "nap" or kind == "sleepy" then
			if t >= 0.5 then
				offset = 6 * 3072 * 192
			end
			v = v + (kind == "nap" and 10 or 3) * t * soft((165 - v) / 42)
			u = u + (kind == "nap" and 10 or 0) * t * soft((140 - v) / 70)
		elseif kind == "curious" then
			u = u - 11 * t * soft((132 - v) / 83)
			v = v + (u - 96) * 0.09 * t * soft((134 - v) / 16)
		end
		if kind and y > 85 and y < 122 then
			local side = x < 96 and -1 or 1
			local ex = x - (blue and 99 or 96) - side * (blue and 13 or 15)
			local ey = y - (blue and 107 or 103)
			local weight = soft((11 - math.abs(ex)) / 4) * soft((11 - math.abs(ey)) / 5)
			if kind == "embarrassed" and ((math.abs(x - 97) - 20) / 7) ^ 2 + ((ey - 10) / 3) ^ 2 < t then
				return rose
			end
			if kind == "excited" then
				v = v - ey * 0.26 * t * weight
				if math.abs(ex) + math.abs(ey) < 3 * t then
					return paper
				end
			elseif kind == "smug" then
				v = v + (ey * 0.55 + ex * 0.28 * side) * t * weight
				if math.abs(x - 98) < 7 and y > 114 then
					v = v + (x - 98) * 0.35 * t
				end
			elseif kind == "read" or kind == "draw" or kind == "embarrassed" then
				v = v - 2 * t * weight
			end
		end
		if index <= 48 and y >= 99 and y < 181 then
			local holding = index >= 25
			local left, right
			if holding or kind == "clap" then
				left, right = 1.93 * t, 1.93 * t
				if kind == "tea" then
					left, right = 2.55 * t, 2.55 * t
				end
				if kind == "draw" then
					right = right + 0.35 * math.sin(5 * t)
				end
			elseif kind == "stretch" then
				left, right = -1.42 * t, -1.42 * t
			else
				left, right = 0, -1.55 * t
			end
			if holding then
				local obj = prop(kind, x, y, t)
				if obj and (math.abs(x - 96) < 16 or kind == "tea") then
					return obj
				end
			end
			local sleeve = arm(x, y, 1, right) or arm(x, y, -1, left)
			if sleeve then
				return sleeve
			end
			if holding then
				local obj = prop(kind, x, y, t)
				if obj then
					return obj
				end
			end
			-- Fill the narrow gap behind the raised sleeve with the dress.
			local a = math.abs(x - 96)
			if
				a > (blue and 16 or 19)
				and y >= (blue and 128 or 129)
				and y < (blue and 149 or 157)
				and (x > 96 or left ~= 0)
			then
				if a > (blue and 18 or 19) + (y - 130) * 0.64 then
					return clear
				end
				return sample(0, 96 + (x > 96 and 1 or -1) * math.min(15, 8 + (y - 130) * 0.24), math.min(156, y + 7))
			end
		end
		local px = sample(offset, u, v)
		if v >= 175 and px:byte(4) < 120 then
			return shadow(x, y, lift)
		end
		return px
	end
end
