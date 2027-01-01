local eyes = dofile("scripts/eyes.lua")
-- Run with nvim -l scripts/compile.lua <cirno.png> <reimu.png>.
-- Each sheet uses the same coordinate system, including the jump and shadow.
local colors = {
	cirno = "06163a 092555 103777 144897 255ab7 3a69c8 5179d1 7496e2 a1bbef 73d9f9"
		.. " 97ffff 4497ac 679bac 7cb4c7 90c7db a5d7ee b6e4fc c4ebff d8f5ff",
	reimu = "170f11 271a18 352422 432f29 533932 65473d 806054 9b7463 410519 670a22"
		.. " 91102b b0082c ce0029 e6002b f21239 ff3354 ff687a ffbc21 ffe444 fff7a3",
}
local common = "151421 282235 403c53 615679 898199 b7b1c6 d4cfe1 ece7f6 ffffff 663934 94594c"
	.. " b6806c d39981 e2ad95 f1c3a8 f8d2bb ffe1cf ffebe2 8a001c d40d1c ff3338 f67472 73e9ff 37baff c3f0ff b994ff ffdb49"
local alphabet = "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789"
local function run(args, stdin)
	local result = vim.system(args, { stdin = stdin }):wait()
	assert(result.code == 0, result.stderr)
	return result.stdout
end

vim.fn.mkdir("lua/fumo/assets", "p")
for index, name in ipairs({ "cirno", "reimu" }) do
	local path = assert(arg[index], "missing sheet")
	assert(run({ "magick", "identify", "-format", "%wx%h", path }) == "3072x1728")
	local rgba = run({ "magick", path, "-depth", "8", "rgba:-" })
	assert(#rgba == 3072 * 1728 * 4)
	local strip = dofile("scripts/tilt.lua")(rgba, name)
	run({
		"magick",
		path,
		"-size",
		"3072x2304",
		"-depth",
		"8",
		"rgba:-",
		"-append",
		"-strip",
		"-define",
		"png:exclude-chunks=date,time",
		"png32:lua/fumo/assets/" .. name .. "-hd.png",
	}, strip)
	rgba = rgba .. strip
	local palette = {}
	local header = { common .. " " .. colors[name] }
	for hex in header[1]:gmatch("%x+") do
		table.insert(palette, { tonumber(hex:sub(1, 2), 16), tonumber(hex:sub(3, 4), 16), tonumber(hex:sub(5), 16) })
	end
	assert(#palette <= #alphabet)
	local function nearest(r, g, b)
		local best, key = math.huge
		for i, c in ipairs(palette) do
			local dist = 2 * (r - c[1]) ^ 2 + 3 * (g - c[2]) ^ 2 + 2 * (b - c[3]) ^ 2
			if dist < best then
				best, key = dist, i
			end
		end
		return alphabet:sub(key, key)
	end
	-- Average premultiplied samples to avoid dark fringes on translucent edges.
	-- Give the darkest stitch a little extra weight in high contrast cells.
	local function sample(x, y, step, ox, oy)
		local red, green, blue, alpha = 0, 0, 0, 0
		local white = 0
		local low, dr, dg, db = 766, 0, 0, 0
		for dy = 0, step - 1 do
			for dx = 0, step - 1 do
				if x + dx >= ox and y + dy >= oy and x + dx < ox + 192 and y + dy < oy + 192 then
					local j = 4 * ((y + dy) * 3072 + x + dx)
					local r, g, b, a = rgba:byte(j + 1, j + 4)
					red, green, blue, alpha = red + r * a, green + g * a, blue + b * a, alpha + a
					if a > 210 and math.min(r, g, b) > 235 then
						white = white + 1
					end
					if a > 210 and r + g + b < low then
						low, dr, dg, db = r + g + b, r, g, b
					end
				end
			end
		end
		if alpha < step * step * (oy >= 14 * 192 and y - oy >= 174 and 47 or 115) then
			return "."
		end
		local r, g, b = red / alpha, green / alpha, blue / alpha
		-- Preserve tiny embroidered lines against skin and white bow trim.
		if r > 165 and r > b + 12 and g > 120 and low < 240 then
			return nearest(dr, dg, db)
		elseif white >= step * step * 0.24 and r > g + 35 then
			return nearest(255, 225, 229)
		end
		if r + g + b - low > 275 then
			r, g, b = r * 0.60 + dr * 0.40, g * 0.60 + dg * 0.40, b * 0.60 + db * 0.40
		end
		return nearest(r, g, b)
	end
	for _, size in ipairs({ 38, 28, 64 }) do
		local step = size == 38 and 5 or size == 64 and 3 or 7
		local margin = (192 - size * step) / 2
		local output = { header[1] }
		for row = 0, (size == 64 and 20 or 8) do
			if row == 9 then
				assert(vim.fn.writefile(output, "lua/fumo/assets/" .. name .. "-hd.txt") == 0)
				output = {}
			end
			if row < 9 or row >= 14 then
				for col = 0, 15 do
					local pixels = {}
					for y = 0, size - 1 do
						for x = 0, size - 1 do
							table.insert(
								pixels,
								sample(
									col * 192 + x * step + margin,
									row * 192 + y * step + margin,
									step,
									col * 192,
									row * 192
								)
							)
						end
					end
					if size == 28 then
						eyes(rgba, 4 * (row * 192 * 3072 + col * 192), name, pixels, nearest)
					end
					local frame = table.concat(pixels)
					assert(frame:find("[^.]"), "empty frame")
					table.insert(output, frame)
				end
			end
		end
		assert(
			vim.fn.writefile(
				output,
				"lua/fumo/assets/" .. name .. (size == 38 and ".txt" or size == 64 and "-poses.txt" or "-compact.txt")
			) == 0
		)
	end
end
