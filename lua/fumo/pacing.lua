local M = {}
-- Use a single timer for both partners. Do not spend active frames on a
-- hidden grid, even when the last visible frame was part of a gesture.
local function interval(p, now)
	if not p.shown then
		return 320
	end
	if p.grab then
		return 40
	end
	if p.motion == "off" then
		return 250
	end
	local age = now - p.active
	local acting = p.until_ms and now < p.until_ms
	if p.motion == "reduced" then
		return acting and 120 or 240
	end
	if p.sprite and not p.sprite.frames then
		return 120
	end
	local lead = p.leader or p
	local idle = now - lead.active
	local phase = idle % 18000
	local social = p.duo and p.duo.social ~= false and phase >= 1700 and phase < 3200
	local chase = p.duo and p.duo.chase ~= false and phase >= 3400 and phase < 7700
	if
		p.walking
		or p.gesture
		or p.air
		or acting
		or p.tiltAt
		or (p.peek and (age < 2300 or p.target ~= p.visible))
		or ((social or chase) and idle < lead.sleep_ms and not lead.pin and not lead.beat)
	then
		return 40
	end
	if age >= p.sleep_ms then
		return 160
	end
	if p.blinkAt and now >= p.blinkAt - 180 then
		return 40
	end
	if p.graphics or (p.leader or p).beat or p.bob then
		return 80
	end
	return 220
end
function M.delay(p, now)
	local ms = interval(p, now)
	return p.peer and math.min(ms, interval(p.peer, now)) or ms
end
local feedback = {
	save = 300,
	dance = 300,
	orbit = 232,
	faceplant = 292,
	error = 84,
	wave = 232,
	clap = 240,
	stretch = 248,
	read = 256,
	tea = 264,
	draw = 272,
	nap = 280,
	smug = 284,
	curious = 288,
	embarrassed = 292,
	sleepy = 296,
	excited = 300,
	search = 135,
	yank = 209,
	sleep = 97,
	type = 116,
	glance = 196,
}
function M.still(p, now)
	if p.until_ms and now < p.until_ms then
		return p.clip and p.clip.frames[1] or feedback[p.action] or 1
	end
	if now - p.active >= p.sleep_ms then
		return 97
	end
	if (p.leader or p).beat then
		return 284
	end
	return 1
end
return M
