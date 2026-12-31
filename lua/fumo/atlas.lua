local M = {}
local keys = "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789"
local directory = vim.fn.fnamemodify(debug.getinfo(1, "S").source:sub(2), ":h") .. "/assets/"
function M.load(name)
	assert(name == "cirno" or name == "reimu")
	local frames = vim.fn.readfile(directory .. name .. ".txt")
	local palette = {}
	for i, color in ipairs(vim.split(table.remove(frames, 1), " ")) do
		palette[keys:sub(i, i)] = "#" .. color
	end
	return { frames = frames, palette = palette, width = 38, height = 19 }
end
return M
