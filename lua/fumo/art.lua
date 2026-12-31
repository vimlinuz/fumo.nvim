local api = vim.api
local ns = api.nvim_create_namespace("fumo")
local M = {}
function M.valid(sprite)
	if type(sprite) ~= "table" or type(sprite.palette) ~= "table" or not sprite.idle then
		return false
	end
	for _, pose in ipairs({ "idle", "blink", "type", "sleep" }) do
		local rows = sprite[pose] or sprite.idle
		if type(rows) ~= "table" or #rows ~= 22 then
			return false
		end
		for i = 1, 22 do
			local row = rows[i]
			if type(row) ~= "string" or #row ~= 19 then
				return false
			end
			for key in row:gmatch("[^.]") do
				local color = sprite.palette[key]
				if not key:match("%w") or type(color) ~= "string" or not color:match("^#%x%x%x%x%x%x$") then
					return false
				end
			end
		end
	end
	return true
end

function M.draw(buf, pose, sprite)
	local rows = sprite[pose] or sprite.idle
	local groups = {}
	local function highlight(a, b)
		local name = string.format("Fumo%d_%d", a:byte(), b:byte())
		if not groups[name] then
			local top, bottom = a ~= "." and sprite.palette[a] or nil, b ~= "." and sprite.palette[b] or nil
			api.nvim_set_hl(0, name, { fg = top or bottom, bg = top and bottom or nil })
			groups[name] = true
		end
		return name
	end
	local lines, marks = {}, {}
	for y = 1, #rows, 2 do
		local line = ""
		for x = 1, 19 do
			local a, b = rows[y]:sub(x, x), rows[y + 1]:sub(x, x)
			if a == "." and b == "." then
				line = line .. " "
			else
				table.insert(marks, { #lines, #line, highlight(a, b) })
				line = line .. (a == "." and "▄" or "▀")
			end
		end
		table.insert(lines, line)
	end
	api.nvim_buf_set_lines(buf, 0, -1, false, lines)
	api.nvim_buf_clear_namespace(buf, ns, 0, -1)
	for _, m in ipairs(marks) do
		api.nvim_buf_set_extmark(buf, ns, m[1], m[2], { end_col = m[2] + 3, hl_group = m[3] })
	end
end
return M
