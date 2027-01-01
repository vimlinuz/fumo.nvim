vim.opt.rtp:prepend(vim.fn.getcwd())
vim.api.nvim_buf_set_lines(0, 0, -1, false, {
	"-- Independent motion | Kitty HD",
	"-- :FumoPlay tilt        watch the collar and feet",
	"-- Wait for breathing, then type and pause.",
	"-- :FumoCharacter reimu  :FumoCharacter cirno",
	"-- Click to pet or drag to pin. Try yy, then :FumoPlay glance.",
	"-- :qa!",
	"",
})
vim.bo.filetype = "lua"
vim.bo.modified = false
vim.api.nvim_win_set_cursor(0, { 7, 0 })
require("fumo").setup({
	variant = "hd",
	size = 36,
	sleep_ms = 60000,
	interactive = true,
	walk = true,
	avoid_code = true,
})
vim.defer_fn(function()
	vim.cmd.FumoPlay("tilt")
end, 1550)
