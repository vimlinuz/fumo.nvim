local M = {}
function M.config(opts)
	local b = opts.blush or {}
	assert(type(b) == "table", "Expected blush table")
	local config = vim.tbl_extend("force", { count = 3, window_ms = 2000, cooldown_ms = 4000 }, b)
	for _, k in ipairs({ "count", "window_ms", "cooldown_ms" }) do
		local n = config[k]
		assert(type(n) == "number" and n % 1 == 0 and n > 0, "Invalid blush " .. k)
	end
	return config
end
function M.pet(p, now)
	local b = p.blush
	local action = "wave"
	if b and b.enabled and p.motion ~= "off" then
		if p.cooldown and now < p.cooldown then
			return
		end
		local times = p.pets or {}
		p.pets = times
		while times[1] and now - times[1] > b.window_ms do
			table.remove(times, 1)
		end
		times[#times + 1] = now
		if #times >= b.count then
			p.pets = {}
			p.cooldown = now + b.cooldown_ms
			action = "embarrassed"
		end
	end
	require("fumo.animation").play(p, action, now)
end
return M
