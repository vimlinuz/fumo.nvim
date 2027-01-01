local M = {}
function M.config(opts)
	local d = opts.duo or {}
	local schedule = opts.schedule or {}
	assert(type(d) == "table" and type(schedule) == "table", "Expected duo and schedule tables")
	local times = {}
	if schedule.enabled and not d.enabled then
		for time, character in pairs(schedule.times or { ["06:00"] = "cirno", ["18:00"] = "reimu" }) do
			assert(type(time) == "string" and time:match("^%d%d:[0-5]%d$") and time < "24:00", "Expected HH:MM")
			assert(character == "cirno" or character == "reimu", "Unknown scheduled companion")
			times[#times + 1] = { time, character }
		end
		assert(#times > 0, "Empty schedule")
		table.sort(times, function(a, b)
			return a[1] < b[1]
		end)
	end
	return d.enabled and vim.deepcopy(d) or nil, times
end
function M.clock()
	return os.date("%H:%M")
end
function M.at(times, clock)
	for i = #times, 1, -1 do
		if times[i][1] <= clock then
			return times[i][2]
		end
	end
	return times[#times][2]
end
function M.place(p, now, limit, row, pose)
	local lead = p.leader or p
	local cfg = lead.duo
	local age = now - lead.active
	local phase = age % 18000
	local x = limit
	local normal = lead.motion == "normal"
	local building = lead.five and now - lead.five < 1100 and lead.action == "dance"
	local free = normal
		and not lead.beat
		and age < lead.sleep_ms
		and not (lead.until_ms and now < lead.until_ms)
		and not (lead.peer.until_ms and now < lead.peer.until_ms)
		and not lead.pin
	if building and normal then
		local t = now - lead.five
		if t < 320 or t > 800 then
			pose = 241 + math.min(7, math.floor(math.min(t, 1100 - t) / 40))
		else
			pose = p.leader and 336 or 333
		end
	elseif free and cfg.chase ~= false and phase >= 3500 and phase < 7600 then
		local t = (phase - 3500) / 4100
		local progress = math.sin(math.pi * t) ^ 2
		if p.leader then
			progress = progress ^ 0.82
		end
		x = limit - math.floor((limit - 1) * progress + 0.5)
		row = math.max(1, row - math.floor((row - 1) * progress * 0.68 + 0.5))
		pose = (t < 0.5 and 33 or 17) + math.floor((phase + (p.leader and 240 or 0)) / 85) % 16
	elseif free and cfg.social ~= false and phase >= 1800 and phase < 3200 then
		local t = phase - 1800 - (p.leader and 350 or 0)
		if t >= 0 and t < 1000 then
			pose = 225 + math.min(7, math.floor(math.min(t, 1000 - t) / 50))
		end
	end
	if
		cfg.sit == false
		and not building
		and not lead.pin
		and (not free or phase < 3500 or phase >= 7600 or cfg.chase == false)
	then
		x = p.leader and 1 or limit
	end
	return x, row, pose
end
return M
