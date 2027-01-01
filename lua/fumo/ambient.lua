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
function M.playing(p, playing)
	if not p or not p.music or not p.music.enabled then
		return
	end
	if playing then
		p.beat = p.beat or vim.uv.now()
	else
		p.beat = nil
	end
end
function M.listen(p)
	if
		not p.music.enabled
		or p.music.playerctl == false
		or p.motion == "off"
		or vim.fn.executable("playerctl") == 0
	then
		return
	end
	-- Only subscribe to playback state. No polling or track information.
	local pending = ""
	local ok, proc = pcall(vim.system, { "playerctl", "--follow", "status" }, {
		stderr = false,
		stdout = function(_, data)
			pending = pending .. (data or "")
			while pending:find("\n") do
				local status, rest = pending:match("^([^\n]*)\n(.*)$")
				pending = rest
				vim.schedule(function()
					if not p.closed then
						M.playing(p, status == "Playing")
					end
				end)
			end
		end,
	}, function()
		vim.schedule(function()
			if not p.closed then
				M.playing(p, false)
			end
		end)
	end)
	if ok then
		p.player = proc
	end
end
function M.pose(p, now, pose)
	local lead = p.leader or p
	local free = p.motion == "normal"
		and now - p.active < p.sleep_ms
		and not p.gesture
		and not p.air
		and not p.tiltAt
		and not p.grab
		and not (p.until_ms and now < p.until_ms)
	if not free then
		p.bob = nil
		return pose
	end
	if lead.beat and (pose == 1 or (pose >= 161 and pose <= 192)) then
		local phase = (now - lead.beat) / (p.leader and 1480 or 1200)
		p.bob = math.floor((1 - math.cos(phase * 2 * math.pi)) * 2.5 + 0.5)
	elseif not lead.beat and p.bob then
		p.bob = p.bob > 2 and p.bob - 2 or nil
	else
		p.bob = nil
	end
	if p.bob and p.bob > 0 then
		return 144 + p.bob
	end
	return pose
end
return M
