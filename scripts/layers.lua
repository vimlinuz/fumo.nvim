-- Trace the underside of the hair and chin in source coordinates.
-- The collar is behind the chin, while the feet pin the torso to the floor.
local cuts = {
	cirno = {
		{ 0, 125 },
		{ 63, 125 },
		{ 72, 129 },
		{ 86, 130 },
		{ 98, 132 },
		{ 112, 130 },
		{ 127, 128 },
		{ 136, 124 },
		{
			191,
			124,
		},
	},
	reimu = {
		{ 0, 123 },
		{ 58, 129 },
		{ 71, 137 },
		{ 74, 123 },
		{ 96, 127 },
		{ 116, 123 },
		{ 116.5, 137 },
		{ 129, 129 },
		{
			191,
			124,
		},
	},
}
local function mask(name)
	local edge = {}
	for i = 2, #cuts[name] do
		local a, b = cuts[name][i - 1], cuts[name][i]
		for x = math.ceil(a[1]), math.floor(b[1]) do
			edge[x] = math.floor(a[2] + (b[2] - a[2]) * (x - a[1]) / (b[1] - a[1]))
		end
	end
	return edge
end
return function(name, sample)
	local edge = mask(name)
	local blue = name == "cirno"
	local function pose(step, settling)
		local t = step <= 8 and 0 or (step - 9) * 2 * math.pi / 32
		local rise = 1.75 * (1 - math.cos(t))
		local angle = step <= 8 and step * (blue and 1 or -0.75)
			or (blue and 2.9 * math.sin(2 * t) or -2.4 * math.sin(t))
		local lag = step <= 8 and -angle * 0.14 or (blue and 1.1 * math.sin(2 * t - 0.85) or -0.85 * math.sin(t - 0.8))
		if settling then
			-- After the head stops, the bow and loose ends overshoot once.
			lag = (blue and 1 or -1) * 2.2 * math.exp(-settling / 3) * math.sin(settling * 0.95)
		end
		local nod = (blue and 1.5 or 1.1) * (1 - math.cos(t - 0.3))
		return function(x, y)
			local bodyY = y + rise * math.max(0, math.min(1, (165 - y) / 32))
			-- Delay outer locks and ribbon tips relative to the rigid face.
			local fringe = math.min(1, math.max(0, (math.abs(x - 96) - 30) / 33, (70 - y) / 40))
			local a = math.rad(angle + fringe * lag)
			local c, s = math.cos(a), math.sin(a)
			local u, v = x - 96, y - 126 + nod
			local hx, hy = 96 + u * c + v * s, 126 - u * s + v * c
			local boundary = edge[math.floor(hx + 0.5)]
			if boundary and hy <= boundary then
				return sample(0, hx, hy)
			end
			if bodyY > edge[x] then
				return sample(0, x, bodyY)
			end
			-- Continue the shoulder under the moving head only across the neckline.
			if x >= 65 and x <= 127 then
				return sample(0, x, edge[x] + 1)
			end
			return "\0\0\0\0"
		end
	end
	return pose
end
