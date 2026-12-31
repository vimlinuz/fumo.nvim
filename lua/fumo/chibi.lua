-- Keep the central face at native resolution. Compress the border and feet
-- instead, so both eye highlights survive in the 24-column preset.
local M = {}
local cols = { 1, 3, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 21, 22, 23, 24, 26, 28 }
local rows = { 1, 3, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 21, 22, 23, 25, 26, 28 }
local function frame(src, name)
	local out = {}
	for _, y in ipairs(rows) do
		for _, x in ipairs(cols) do
			local i = (y - 1) * 28 + x
			local key = src:sub(i, i)
			-- Rescue small detached particles that fall between samples.
			if key == "." and (x < 7 or x > 22) then
				local neighbor = src:sub(i + 1, i + 1)
				if x < 28 and (neighbor == "w" or neighbor == "U" or neighbor == "z") then
					key = neighbor
				end
			end
			out[#out + 1] = key
		end
	end
	for y = 8, 15 do
		local start = 24 * (y - 1)
		local eyes = {}
		for x = 6, 19 do
			local i = start + x
			if out[i] == "h" and out[i + 1] == "a" and out[i + 24] == "a" then
				eyes[#eyes + 1] = i
			end
		end
		if #eyes == 2 then
			local a, b = eyes[1], eyes[2]
			for i = a - 1, b + 2 do
				out[i + 48] = "p"
				out[i + 72] = "p"
			end
			for _, i in ipairs(eyes) do
				out[i] = "i"
				out[i + 25] = name == "cirno" and "F" or "N"
			end
			out[a + 47], out[b + 50] = "v", "v"
			out[math.floor((a + b + 1) / 2) + 72] = "j"
			break
		end
	end
	return table.concat(out)
end
function M.load(name)
	local sprite = require("fumo.atlas").load(name, "compact")
	sprite.width, sprite.height = 24, 12
	for i, pixels in ipairs(sprite.frames) do
		sprite.frames[i] = frame(pixels, name)
	end
	sprite.palette.v = "#ff969c"
	if name == "cirno" then
		sprite.palette.E = "#2159bd"
		sprite.palette.Q = "#bdeaff"
	else
		sprite.palette.P = "#e80e32"
		sprite.palette.E = "#452d30"
	end
	return sprite
end
return M
