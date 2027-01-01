local M = {}
local gestures =
	{ "wave", "clap", "stretch", "read", "tea", "draw", "nap", "smug", "curious", "embarrassed", "sleepy", "excited" }
local first = {}
M.durations = { float = 2360 }
for i, key in ipairs(gestures) do
	first[key] = i <= 7 and 225 + (i - 1) * 8 or 281 + (i - 8) * 4
	if i > 1 then
		M.durations[key] = i >= 4 and i <= 7 and 3600 or 1600
	end
end
local hobbies = { "read", "tea", "draw", "nap" }
function M.hobby(p, now, sleep)
	local age = now - p.active
	if
		p.motion ~= "normal"
		or age < 8200
		or age >= sleep
		or p.walking
		or p.grab
		or (p.until_ms and now < p.until_ms)
	then
		return
	end
	local n = math.floor((age - 8200) / 5300)
	local elapsed = age - 8200 - n * 5300
	if elapsed < 3600 and age - elapsed + 3600 <= sleep then
		return hobbies[n % 4 + 1], elapsed
	end
end
local function gesture(action, t, length)
	local count = first[action] < 281 and 8 or 4
	local ramp = math.min(t, length - t, 400) / 400
	local amount = 0.5 - 0.5 * math.cos(math.pi * ramp)
	if ramp == 1 then
		local phase = t - 400
		if action == "clap" or action == "wave" then
			amount = 1 - 0.44 * math.sin(phase * math.pi / 260) ^ 2
		elseif action == "draw" or action == "read" or action == "tea" then
			amount = 1
				- (action == "tea" and 0.23 or 0.13)
					* math.sin(phase * math.pi / (action == "draw" and 410 or 1300)) ^ 2
		end
	end
	return math.floor(amount * count + 0.5)
end
-- Slew the visible arm pose toward rest before changing props. Keep the
-- latest event clock running so a burst of input cannot queue reactions.
function M.sample(p, now, pose, x, y, sleep)
	if p.motion ~= "normal" then
		return pose, x, y
	end
	local action = p.until_ms and now < p.until_ms and p.action
	local t = action and now - p.since or 0
	local length = action and p.until_ms - p.since or 3600
	if not action then
		action, t = M.hobby(p, now, sleep)
	end
	if p.air and action ~= p.air.action then
		local frame = math.max(p.air.frame, 2 * p.air.last - 15 - p.air.frame) + 2 * math.floor((now - p.air.time) / 40)
		if frame < p.air.last then
			return frame, p.air.x, 0
		end
		p.air = nil
	end
	local function airborne(frame, last)
		p.air = { frame = frame, last = last, time = now, action = action, x = x }
		return frame, x, 0
	end
	local goal = first[action] and gesture(action, t, length) or 0
	local prev = p.gesture
	if prev and prev.name ~= action then
		local step = prev.step - math.floor((now - prev.last) / 40) * 2
		if step > 0 then
			return first[prev.name] + step - 1, 0, 0
		end
		p.gesture = nil
	end
	if first[action] then
		local step = math.min(goal, (p.gesture and p.gesture.step or 0) + 2)
		p.gesture = { name = action, step = step, last = now }
		return step == 0 and 1 or first[action] + step - 1, 0, 0
	end
	if action == "float" or action == "orbit" then
		return airborne(317 + math.floor(t / length * 16), 332)
	end
	if action == "save" or (action == "dance" and pose >= 65 and pose <= 80) then
		return airborne(301 + pose - 65, 316)
	end
	if action == "dance" and pose >= 113 and pose <= 128 then
		return airborne(301 + pose - 113, 316)
	end
	if action == "left" or action == "right" then
		local dir = action == "left" and 336 or 333
		if t < 80 then
			return dir, 0, 0
		end
		if t < 160 or length - t < 80 then
			return dir == 336 and 335 or 334, 0, 0
		end
	end
	p.air = nil
	return pose, x, y
end
return M
