local M = {}
function M.parse(value)
	if value == nil or value == "compact" then
		return 28
	end
	if value == "full" then
		return 38
	end
	assert(
		type(value) == "number" and value % 1 == 0 and value >= 12 and value <= 96,
		"Expected size 12–96, compact or full"
	)
	return value
end
function M.fit(request)
	return math.min(request, vim.o.columns - 3, (vim.o.lines - vim.o.cmdheight - 4) * 2)
end
-- Resample only frames actually shown. Keep the original atlas for later resizes.
function M.scale(source, width)
	if source.width == width then
		return source
	end
	local height = math.ceil(width / 2)
	local indices = {}
	for y = 0, 2 * height - 1 do
		local sy = math.floor((y + 0.5) * source.height / height)
		for x = 0, width - 1 do
			indices[#indices + 1] = sy * source.width + math.floor((x + 0.5) * source.width / width) + 1
		end
	end
	local slots, nextSlot = {}, 1
	local frames = setmetatable({}, {
		__index = function(cache, i)
			local input = source.frames[i]
			local out = {}
			for j, k in ipairs(indices) do
				out[j] = input:sub(k, k)
			end
			if slots[nextSlot] then
				cache[slots[nextSlot]] = nil
			end
			slots[nextSlot] = i
			nextSlot = nextSlot % 24 + 1
			cache[i] = table.concat(out)
			return cache[i]
		end,
	})
	return { width = width, height = height, palette = source.palette, frames = frames }
end
return M
