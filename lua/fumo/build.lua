-- The default tee pipeline reports tee's exit code, even when make fails.
-- Preserve live output where the shell exposes pipeline statuses.
local function pipe()
	local shell = vim.fn.fnamemodify(vim.o.shell, ":t")
	if shell == "bash" then
		return "2>&1 | tee %s; exit ${PIPESTATUS[0]}"
	elseif shell == "zsh" then
		return "2>&1 | tee %s; exit ${pipestatus[1]}"
	elseif shell == "fish" then
		return "2>&1 | tee %s; exit $pipestatus[1]"
	end
	return ">%s 2>&1"
end
return function(group, result)
	local restore
	local function finish()
		if restore then
			restore()
		end
	end
	vim.api.nvim_create_autocmd("QuickFixCmdPre", {
		group = group,
		pattern = { "make", "lmake" },
		callback = function()
			finish()
			local original = vim.o.shellpipe
			if original ~= "2>&1| tee" then
				return
			end
			local temporary = pipe()
			vim.o.shellpipe = temporary
			local function reset()
				if restore ~= reset then
					return
				end
				restore = nil
				if vim.o.shellpipe == temporary then
					vim.o.shellpipe = original
				end
			end
			restore = reset
			vim.schedule(reset) -- Also recover when :make aborts before Post.
		end,
	})
	vim.api.nvim_create_autocmd("QuickFixCmdPost", {
		group = group,
		pattern = { "make", "lmake" },
		callback = function()
			local code = vim.v.shell_error
			finish()
			result(code)
		end,
	})
	return finish
end
