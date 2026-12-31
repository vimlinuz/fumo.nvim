-- Two color swatches for exercising the renderer without character assets.
local function frame(top, key)
	local rows = {}
	for i = 1, 22 do
		local fill = i >= top and i < top + 12
		rows[i] = fill and ("...." .. string.rep(i % 2 == 0 and key or "b", 11) .. "....") or string.rep(".", 19)
	end
	return rows
end
local function swatch(color)
	return {
		palette = { a = color, b = "#323646" },
		idle = frame(3, "a"),
		blink = frame(3, "b"),
		type = frame(1, "a"),
		sleep = frame(11, "a"),
	}
end
return { cirno = swatch("#f79672"), reimu = swatch("#78dfc2") }
