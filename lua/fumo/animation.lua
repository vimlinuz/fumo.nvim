local motion = require("fumo.motion")
local M = {}
-- Start each blink after a fresh idle interval. Use libuv entropy so separate
-- editor sessions do not share a sequence or reseed the user's Lua RNG.
local function delay()
	local a, b = vim.uv.random(2):byte(1, 2)
	return 2400 + (a * 256 + b) % 2401
end
local function idle(p, now)
	if p.blinkAnchor ~= p.active then
		p.blinkAnchor = p.active
		p.blinkAt = now + delay()
		p.rest = now
	end
	local elapsed = now - p.blinkAt
	if elapsed < 0 then
		if p.graphics and elapsed >= -50 then
			return 10
		end
		local age = now - p.active
		if p.motion == "normal" then
			if p.lookUntil and now < p.lookUntil and p.gaze then
				return p.gaze
			end
			local glance = age % (p.character == "cirno" and 7800 or 10700)
			if glance >= 6500 and glance < 7000 then
				return p.character == "cirno" and 195 or 196
			end
			-- End on the neutral tile before the eyelids close.
			if p.graphics and (type(p.graphics) ~= "table" or not p.graphics.indexed) and age >= 500 then
				local t = (now - p.rest) / (p.blinkAt - p.rest)
				return 161 + math.min(31, math.floor(t * 32))
			end
		end
		return 1
	end
	-- The original eyes close through tiles 11, 12 and 13.
	if p.graphics and elapsed >= 200 and elapsed < 240 then
		return 14
	end
	if elapsed < 240 then
		return 11 + math.floor(elapsed / 80)
	end
	p.blinkAt = now + delay()
	p.rest = now
	return 1
end
-- Sheet row, milliseconds per frame. Hold the neutral pose between blinks.
local poses = require("fumo.poses")
local clips = {
	idle = { 1, 110 },
	yank = { 13, 70 },
	glance = { 13, 50 },
	right = { 2, 65 },
	left = { 3, 65 },
	wave = { 4, 85 },
	save = { 5, 55 },
	error = { 6, 90 },
	sleep = { 7, 170 },
	type = { 8, 40 },
	search = { 9, 90 },
}
for name, duration in pairs(poses.durations) do
	clips[name] = { 1, duration / 16 }
end
function M.play(p, name, now)
	local lead = p.leader or p
	lead.five = nil -- A new reaction on either partner interrupts the shared gesture.
	if lead.wake then
		lead.wake()
	end
	p.tiltAt = nil
	p.clip = nil
	if name == "tilt" then
		p.active, p.since, p.action, p.until_ms, p.tiltAt = now, now, nil, nil, now
		if p.motion ~= "normal" then
			p.tiltAt = nil
		end
		return
	end
	if name == "faceplant" then
		p.active, p.since, p.action, p.until_ms = now, now, name, now + 1680
		return
	end
	if name == "dance" or name == "orbit" then
		p.active, p.since, p.action, p.until_ms =
			now, now, name, now + (name == "orbit" and motion.orbit or motion.duration)
		return
	end
	local clip = clips[name]
	assert(clip, "Unknown animation")
	p.active = now
	if p.action == "error" and now < p.until_ms and name ~= "save" then
		return
	end
	if p.action ~= name or now >= p.until_ms then
		p.action = name
		p.since = now
	end
	p.until_ms = now + clip[2] * 16
	if name == "type" and p.motion == "normal" then
		p.tiltAt = now + 820
	end
end
function M.frame(p, now, sleep_ms)
	local name
	local elapsed = now - p.active
	if p.action and now < p.until_ms then
		name, elapsed = p.action, now - p.since
		if p.clip then
			return p.clip.frames[1 + math.floor(elapsed / p.clip.ms)]
		end
	elseif elapsed >= sleep_ms then
		p.tiltAt = nil
		name, elapsed = "sleep", elapsed - sleep_ms
	elseif p.tiltAt and now >= p.tiltAt then
		local t = now - p.tiltAt
		if t < 880 then
			-- Eight steps each way with a short hold at the apex.
			return 145 + math.min(7, math.floor(math.min(t, 879 - t) / 40))
		end
		if p.graphics and (type(p.graphics) ~= "table" or not p.graphics.indexed) and t < 1200 then
			return 217 + math.floor((t - 880) / 40)
		end
		p.tiltAt = nil
		return idle(p, now)
	else
		return idle(p, now)
	end
	if name == "faceplant" then
		-- Close the eyes, fall quickly, stay down, then rise more slowly.
		if p.motion ~= "normal" then
			return 81 + math.floor(elapsed / 105)
		end
		if elapsed < 120 or elapsed >= 1560 then
			return 12
		end
		return 153 + math.min(7, math.floor((elapsed - 120) / 40), math.floor((1559 - elapsed) / 80))
	end
	if name == "yank" then
		return 201 + math.floor(elapsed / 70) % 16
	end
	if name == "glance" then
		return elapsed < 400 and 196 or 197
	end
	local clip = clips[name]
	if name == "dance" or name == "orbit" then
		return 1
	end
	return (clip[1] - 1) * 16 + math.floor(elapsed / clip[2]) % 16 + 1
end
return M
