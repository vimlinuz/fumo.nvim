-- Positions are measured inward from the resting corner. Each phrase ends
-- at rest. Sampling elapsed time keeps skipped timer ticks from drifting.
local M = { duration = 2880 }
local function ease(t)
	return (1 - math.cos(math.pi * t)) / 2
end
local function pulse(t)
	return math.sin(math.pi * t) ^ 2
end
local function frame(row, t)
	return (row - 1) * 16 + 1 + math.min(15, math.floor(t * 16))
end
local function dance(name, ms)
	if name == "cirno" then
		local beat = math.floor(ms / 720)
		local t = ms % 720 / 720
		local x = beat % 2 == 0 and ease(t) or 1 - ease(t)
		return frame(beat % 2 == 0 and 5 or 8, t), 4 * x, 2 * pulse(t)
	end
	-- A slower two-count sway followed by a bow and a smaller rebound.
	if ms < 1920 then
		local t = ms % 960 / 960
		return frame(ms < 960 and 3 or 2, t), 3 * pulse(ms / 1920), 0
	end
	-- Dip into the closed-eye idle frame, then spring back with sparkles.
	if ms < 2160 then
		local t = (ms - 1920) / 240
		return 10 + math.floor(4 * t), 0, -pulse(t)
	end
	local t = (ms - 2160) / 720
	local lift = t < 0.7 and 2 * pulse(t / 0.7) or 0.9 * pulse((t - 0.7) / 0.3)
	return frame(5, t), 0, lift
end
function M.sample(p, now, pose, sleep_ms)
	if p.motion == "off" then
		return 1, 0, 0
	end
	local action = p.until_ms and now < p.until_ms and p.action
	local age = now - p.active
	if p.motion == "reduced" then
		if action == "dance" then
			return frame(4, (now - p.since) / M.duration), 0, 0
		end
		return pose, 0, 0
	end
	if action == "dance" then
		return dance(p.character, now - p.since)
	end
	if action == "type" then
		local t = math.min(1, (now - p.since) / 360)
		return pose, p.character == "reimu" and pulse(t) or 0, p.character == "cirno" and pulse(t) or 0
	end
	if action == "save" then
		local t = (now - p.since) / (p.until_ms - p.since)
		if p.character == "cirno" then
			return pose, 2 * pulse(t), pulse(t)
		end
		return pose, 0, t < 0.7 and pulse(t / 0.7) or 0.75 * pulse((t - 0.7) / 0.3)
	end
	if not action and age >= 12000 and age < sleep_ms and age % 12000 < 1120 then
		local t = age % 12000 / 1120
		return frame(math.floor(age / 12000) % 2 == 0 and 2 or 3, t), pulse(t), 0
	end
	return pose, 0, 0
end
return M
