vim.opt.rtp:prepend(vim.fn.getcwd())
vim.api.nvim_buf_set_lines(0, 0, -1, false, {
	"-- Fumo  /  type here, then pause in Insert mode",
	"-- Leave this window and return to peek.",
	"-- Wait a few seconds for a blink.",
	"-- :FumoCharacter reimu    :FumoCharacter cirno",
	"-- :FumoPlay dance         :FumoPlay faceplant",
	"-- :FumoPlay error         :qa!",
	"",
	"",
})
vim.bo.filetype = "lua"
vim.bo.modified = false
vim.api.nvim_win_set_cursor(0, { 8, 0 })
require("fumo").setup({ variant = "hd", size = 32, behavior = "peek" })
