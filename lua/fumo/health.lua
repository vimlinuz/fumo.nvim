local M = {}
function M.check()
	local health = vim.health
	health.start("Fumo")
	local status = require("fumo").status()
	health.info(("Selected %s, renderer %s"):format(status.character, status.renderer))
	if vim.fn.strdisplaywidth("▀▄") == 2 then
		health.ok("Half-block glyph widths are compatible")
	else
		health.warn("Use single-cell block glyphs")
	end
	if require("fumo.kitty").open(status.character) then
		health.ok("Direct local Kitty graphics available")
	else
		health.info("No direct Kitty TUI detected. HD uses the indexed fallback.")
	end
	for _, name in ipairs({ "cirno", "reimu" }) do
		for _, suffix in ipairs({ "-poses.txt", "-hd.png", "-hd.txt", "-compact.txt", ".txt" }) do
			local path = "lua/fumo/assets/" .. name .. suffix
			if #vim.api.nvim_get_runtime_file(path, false) == 0 then
				health.error("Missing " .. path)
			end
		end
	end
end
return M
