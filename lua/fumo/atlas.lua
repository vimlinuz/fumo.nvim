local M = {}
local keys = "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789"
local directory = vim.fn.fnamemodify(debug.getinfo(1, "S").source:sub(2), ":h") .. "/assets/"
function M.load(name, size)
	assert(name == "cirno" or name == "reimu")
	local compact = size == "compact"
	local frames = vim.fn.readfile(directory .. name .. (compact and "-compact.txt" or ".txt"))
	local palette = {}
	for i, color in ipairs(vim.split(table.remove(frames, 1), " ")) do
		palette[keys:sub(i, i)] = "#" .. color
	end
	return { frames = frames, palette = palette, width = compact and 28 or 38, height = compact and 14 or 19 }
end
return M
