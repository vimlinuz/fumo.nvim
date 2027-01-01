vim.opt.rtp:prepend(".")
local ambient = require("fumo.ambient")
local a, b = { motion = "normal" }, { motion = "normal" }
a.blush = ambient.config({})
ambient.pet(a, 0)
assert(not a.pets and a.action == "wave")
a.blush = ambient.config({ blush = { enabled = true } })
b.blush = a.blush
for _, time in ipairs({ 100, 3000, 3500 }) do
	ambient.pet(a, time)
end
ambient.pet(b, 3600)
assert(#a.pets == 2 and #b.pets == 1)
ambient.pet(a, 4000)
assert(a.action == "embarrassed" and b.action == "wave")
ambient.pet(a, 4400)
assert(#a.pets == 0 and a.cooldown == 8000)
assert(not pcall(ambient.config, { blush = { count = -1 } }))
