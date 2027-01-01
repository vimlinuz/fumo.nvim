local M = {}
local keys = "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789"
local directory = vim.fn.fnamemodify(debug.getinfo(1, "S").source:sub(2), ":h") .. "/assets/"
function M.load(name, size)
	assert(name == "cirno" or name == "reimu")
	local width = size == "hd" and 64 or size == "compact" and 28 or 38
	local frames = vim.fn.readfile(
		directory .. name .. (size == "hd" and "-hd.txt" or size == "compact" and "-compact.txt" or ".txt")
	)
	local palette = {}
	for i, color in ipairs(vim.split(table.remove(frames, 1), " ")) do
		palette[keys:sub(i, i)] = "#" .. color
	end
	return { frames = frames, palette = palette, width = width, height = width / 2 }
end
function M.poses(name, width)
	local frames = vim.fn.readfile(directory .. name .. "-poses.txt")
	return require("fumo.size").scale({ frames = frames, width = 64, height = 32 }, width).frames
end
return M
