-- The eye line sits a little above 60% in the resting frames.
-- Ease toward the target from the current crop, even when interrupted.
return function(p, height, now)
	local low = math.ceil(height * 0.73)
	local target = (
		require("fumo.poses").hobby(p, now, p.sleep_ms or 30000)
		or now - p.active < 1800
		or p.until_ms and now < p.until_ms
	)
			and height
		or low
	-- A quick return while fully visible gets a small dip before rising.
	if p.returned and now - p.returned < 200 and p.dip then
		target = low
	end
	if p.target ~= target then
		p.from = math.min(height, p.visible or low)
		p.target = target
		p.transition = now
	end
	local t = math.min(1, (now - p.transition) / 400)
	local eased = t * t * (3 - 2 * t)
	p.visible = math.max(low, math.min(height, math.floor(p.from + (target - p.from) * eased + 0.5)))
	return p.visible
end
