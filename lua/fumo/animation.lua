local motion = require("fumo.motion")
local M = {}
-- Sheet row, milliseconds per frame. Hold the neutral pose between blinks.
local clips = {
	idle = { 1, 110 },
	right = { 2, 65 },
	left = { 3, 65 },
	wave = { 4, 85 },
	save = { 5, 55 },
	error = { 6, 90 },
	sleep = { 7, 170 },
	type = { 8, 40 },
	search = { 9, 90 },
}
function M.play(p, name, now)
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
end
function M.frame(p, now, sleep_ms)
	local name, elapsed = "idle", now - p.active
	if p.action and now < p.until_ms then
		name, elapsed = p.action, now - p.since
	elseif elapsed >= sleep_ms then
		name, elapsed = "sleep", elapsed - sleep_ms
	else
		elapsed = math.max(0, elapsed % 4400 - 2640)
	end
	local clip = clips[name]
	if name == "dance" or name == "orbit" then
		return 1
	end
	return (clip[1] - 1) * 16 + math.floor(elapsed / clip[2]) % 16 + 1
end
return M
