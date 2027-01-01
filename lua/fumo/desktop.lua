local directory = vim.fn.fnamemodify(debug.getinfo(1, "S").source:sub(2), ":p:h") .. "/assets/"
local M = {}
function M.attach(p)
	if not vim.g.neovide or not vim.env.DISPLAY or vim.env.WAYLAND_DISPLAY or vim.fn.executable("fumo-x11") == 0 then
		return
	end
	local job
	local function fallback()
		if p.closed or not p.desktop then
			return
		end
		p.desktop = nil
		if p.graphics then
			p.graphics = nil
			p.sprite = p.source
			p.pose = nil
			p.sprite.groups = nil
			if (p.leader or p).wake then
				(p.leader or p).wake()
			end
		end
	end
	local ok, id = pcall(
		vim.fn.jobstart,
		{ "fumo-x11", tostring(vim.uv.os_getppid()), directory .. p.character .. "-hd.png" },
		{
			on_exit = fallback,
			on_stdout = function(_, lines)
				if p.closed or not p.desktop or lines[1] ~= "ready" then
					return
				end
				local function send(frame, row, col, width, height, full)
					local msg = { frame, row, col, width, height, full, vim.o.columns, vim.o.lines }
					local sent, bytes = pcall(vim.fn.chansend, job, table.concat(msg, " ") .. "\n")
					if not sent or bytes == 0 then
						-- Finish the current draw before invalidating its cached pose.
						vim.schedule(function()
							if not p.closed and p.desktop == job then
								pcall(vim.fn.jobstop, job)
								fallback()
							end
						end)
					end
				end
				p.graphics = {
					name = "desktop",
					draw = send,
					clear = function()
						send(0, 0, 0, 0, 0, 0)
					end,
				}
				-- Force the next layout pass to remove any temporary block rendering.
				p.sprite = { frames = {} }
				p.pose = nil
			end,
		}
	)
	if ok and id > 0 then
		job = id
		p.desktop = id
	end
end
return M
