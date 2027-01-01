local pacing = require("fumo.pacing")
local poses = require("fumo.poses")
local motion = require("fumo.motion")
local renderer = "auto"
local mode = "normal"
local variant = "classic"
local peek = false
local sizing = require("fumo.size")
local overlay = require("fumo.overlay")
local api, uv = vim.api, vim.uv
local art = require("fumo.art")
local anim = require("fumo.animation")
local render = require("fumo.render")
local M = {}
local duo = require("fumo.duo")
local scheduled
local pair, times = nil, {}
local plush
local interaction = require("fumo.interaction")
local options = {}
local ambient = require("fumo.ambient")
local blush
local music = {}
local greeted, greeting = false, true
local character, artwork = "cirno", {}
local defaultsActions = {
	"yank",
	"glance",
	"tilt",
	"faceplant",
	"dance",
	"orbit",
	"wave",
	"save",
	"error",
	"search",
	"type",
	"sleep",
	"left",
	"right",
	"idle",
}
vim.list_extend(defaultsActions, vim.tbl_keys(poses.durations))
local actions, clips = {}, {}
local choices = { "cirno", "reimu" }
local sleep_ms = 30000
local size = 28

local function hide(p)
	p.shown = false
	if p.graphics then
		p.graphics.clear()
		p.pose = nil
	end
	overlay.clear(p)
	if p.win and api.nvim_win_is_valid(p.win) then
		api.nvim_win_close(p.win, true)
	end
	p.win = nil
end

local function update(p)
	if plush ~= (p.leader or p) then
		return
	end
	if p.source then
		local fitted = sizing.fit(size)
		if p.duo then
			fitted = math.min(fitted, math.floor((vim.o.columns - 3) / 2))
		end
		if fitted < 12 then
			hide(p)
			return
		end
		if p.sprite.width ~= fitted then
			p.sprite = p.graphics and { width = fitted, height = math.ceil(fitted / 2), frames = {} }
				or sizing.scale(p.source, fitted)
			p.sprite.groups = nil
			p.pose = nil
			hide(p)
		end
	end
	local width, height = p.sprite.width or 19, p.sprite.height or 11
	if peek and p.source and mode == "normal" then
		height = require("fumo.peek")(p, height, uv.now())
	end
	local span = p.duo and width * 2 or width
	local limit = vim.o.columns - span - 1
	local row = vim.o.lines - vim.o.cmdheight - height - 2
	if limit < 1 or row < 1 or vim.fn.strdisplaywidth("▀▄") ~= 2 then
		hide(p)
		return
	end
	local now = uv.now()
	local elapsed = now - p.active
	local phase = elapsed % 8000
	local pose = "idle"
	if elapsed >= sleep_ms then
		pose = "sleep"
	elseif p.typed and uv.now() - p.typed < 200 then
		pose = "type"
	elseif mode == "normal" and phase >= 2400 and phase < 2600 then
		pose = "blink"
	end
	if p.sprite.frames then
		pose = mode == "reduced" and pacing.still(p, now) or anim.frame(p, now, sleep_ms)
	end
	local dx, dy = 0, 0
	if p.sprite.frames and mode ~= "reduced" then
		pose, dx, dy = motion.sample(p, now, pose, sleep_ms)
		pose, dx, dy = poses.sample(p, now, pose, dx, dy, sleep_ms)
		pose = ambient.pose(p, now, pose)
	elseif mode == "off" then
		pose = "idle"
	end
	local col = limit
	if p.source then
		local lead = p.leader or p
		if p.duo then
			col, row, pose = duo.place(p, now, limit, row, pose)
			dx, dy = 0, 0
		end
		col, row, pose = interaction.place(lead, limit, row, span, height, pose, sleep_ms, col)
	end
	local cursor = api.nvim_win_get_cursor(0)
	local pos = vim.fn.screenpos(0, cursor[1], cursor[2] + 1)
	local x, y = pos.curscol - 1, pos.row - 1
	-- Reserve the whole path while moving to prevent corner oscillation.
	local pad = mode == "normal" and p.source and math.min(4, math.max(0, limit - 2)) or 0
	if
		x >= col - 1 - pad
		and x <= col + span + pad
		and y >= row - 1 - math.min(2, math.max(0, row - 2))
		and y <= row + height + 1
	then
		col = x > span + 1 + pad and 1 or limit
		if x >= col - 1 - pad and x <= col + span + pad then
			if y <= height + 1 then
				hide(p)
				return
			end
			row = 1
		end
	end
	dx, dy = math.floor(dx + 0.5), math.floor(dy + 0.5)
	if col == limit then
		col = math.max(1, col - math.min(dx, pad))
	else
		col = math.min(limit, col + math.min(dx, pad))
	end
	if row > 1 then
		row = math.max(2, row - dy)
	end
	if p.peer then
		col = col + width
	end
	if p.lookUntil and uv.now() < p.lookUntil then
		local gx, gy = x - col - width / 2, y - row - height / 2
		local ix = math.abs(gx) < width / 5 and 0 or gx < 0 and -1 or 1
		local iy = math.abs(gy) < height / 4 and 0 or gy < 0 and -1 or 1
		local index = iy * 3 + ix + 5
		p.gaze = index == 5 and 1 or 192 + index - (index > 5 and 1 or 0)
	end
	if p.graphics then
		p.shown = true
		if
			p.pose ~= pose
			or p.row ~= row
			or p.col ~= col
			or p.height ~= height
			or (p.graphics.valid and not p.graphics.valid())
		then
			p.graphics.draw(pose, row, col, width, height, p.sprite.height)
		end
		p.pose, p.row, p.col = pose, row, col
		p.height = height
		return
	end
	if not api.nvim_buf_is_loaded(p.buf) then
		if api.nvim_buf_is_valid(p.buf) then
			vim.fn.bufload(p.buf)
		else
			p.buf = api.nvim_create_buf(false, true)
		end
		p.pose = nil
		p.sprite.groups = nil
		overlay.clear(p)
	end
	if pose ~= p.pose then
		if p.sprite.frames then
			p.sprite.character = p.character
			render.draw(p.buf, p.sprite, pose)
		else
			art.draw(p.buf, pose, p.sprite)
		end
		p.pose = pose
	end
	p.shown = true
	if vim.g.neovide and p.sprite.frames and not p.duo then
		if overlay.show(p, row, col, height) then
			p.row, p.col, p.height = row, col, height
			if p.win and api.nvim_win_is_valid(p.win) then
				api.nvim_win_close(p.win, true)
			end
			p.win = nil
			return
		end
		overlay.clear(p)
	end
	local config = {
		relative = "editor",
		row = row,
		col = col,
		width = width,
		height = height,
		focusable = false,
		style = "minimal",
		noautocmd = true,
		zindex = 45,
	}
	if
		not p.win
		or not api.nvim_win_is_valid(p.win)
		or api.nvim_win_get_tabpage(p.win) ~= api.nvim_get_current_tabpage()
	then
		hide(p)
		p.win = api.nvim_open_win(p.buf, false, config)
		vim.wo[p.win].winhighlight = "NormalFloat:Normal"
	elseif p.row ~= row or p.col ~= col or p.height ~= height then
		api.nvim_win_set_config(p.win, { relative = "editor", row = row, col = col, height = height })
	end
	p.shown = true
	p.row, p.col = row, col
	p.height = height
end

local function release(p)
	p.closed = true
	if p.desktop then
		pcall(vim.fn.jobstop, p.desktop)
	end
	if p.player then
		pcall(p.player.kill, p.player, 15)
	end
	if p.detach then
		p.detach()
	end
	if p.restoreBuild then
		p.restoreBuild()
	end
	if p.timer then
		p.timer:close()
	end
	api.nvim_del_augroup_by_id(p.group)
	hide(p)
	if api.nvim_buf_is_valid(p.buf) then
		api.nvim_buf_delete(p.buf, { force = true })
	end
end

function M.stop()
	local p = plush
	if not p then
		return
	end
	plush = nil
	if p.peer then
		release(p.peer)
	end
	release(p)
end
function M.playback(playing)
	assert(type(playing) == "boolean", "Expected boolean")
	ambient.playing(plush, playing)
end
function M.build(code)
	assert(type(code) == "number", "Expected a numeric build exit code")
	if plush and plush.sprite.frames then
		local now = uv.now()
		local reaction = code == 0 and "dance" or "faceplant"
		anim.play(plush, reaction, now)
		if plush.peer then
			anim.play(plush.peer, reaction, now)
			plush.five = code == 0 and plush.duo.high_five ~= false and now or nil
		end
	end
end

function M.status()
	return {
		character = character,
		partner = plush and plush.peer and plush.peer.character,
		renderer = not plush and "stopped"
			or plush.graphics and (plush.graphics.name or "kitty")
			or plush.overlay and "overlay"
			or "blocks",
	}
end
local function create(name, leader)
	local sprite = artwork[name]
	local graphics = not sprite
			and (renderer == "kitty" or renderer == "auto")
			and (variant == "hd" or renderer == "kitty")
			and require("fumo.kitty").open(name)
		or nil
	if not sprite and not pair and (renderer == "sixel" or renderer == "iterm2") then
		graphics = require("fumo.terminal").open(renderer, name)
	end
	if graphics then
		sprite = { frames = {} }
	elseif not sprite then
		if variant == "chibi" then
			sprite = require("fumo.chibi").load(name)
		else
			sprite = require("fumo.atlas").load(name, variant == "hd" and "hd" or size <= 28 and "compact" or "full")
		end
	elseif not art.valid(sprite) or sprite.frames or sprite.width or sprite.height then
		vim.notify("fumo.nvim - invalid custom artwork for " .. name, vim.log.levels.WARN)
		return
	end
	local p = {
		sprite = sprite.frames and sprite or vim.deepcopy(sprite),
		character = name,
		motion = mode,
		sleep_ms = sleep_ms,
		peek = peek,
		source = sprite.frames and sprite or nil,
		graphics = graphics,
		buf = api.nvim_create_buf(false, true),
		active = uv.now(),
		leader = leader,
		blush = blush,
		music = music,
		group = api.nvim_create_augroup(leader and "FumoPeer" or "Fumo", { clear = true }),
	}
	api.nvim_create_autocmd({ "CursorMoved", "CursorMovedI", "InsertCharPre", "InsertEnter", "BufEnter" }, {
		group = p.group,
		callback = function(ev)
			p.active = uv.now()
			if ev.event == "InsertCharPre" then
				p.typed = p.active
			elseif ev.event ~= "CursorMovedI" then
				p.typed = nil
			end
		end,
	})
	if p.sprite.frames then
		require("fumo.events").attach(p)
		interaction.attach(p, options)
		if renderer == "desktop" then
			require("fumo.desktop").attach(p)
		end
		if not greeted and greeting and mode == "normal" and #api.nvim_list_uis() > 0 then
			greeted = true
			anim.play(p, "wave", uv.now())
		end
		if not leader then
			p.restoreBuild = require("fumo.build")(p.group, M.build)
		end
	end
	api.nvim_create_autocmd("ColorScheme", {
		group = p.group,
		callback = function()
			p.pose = nil
			p.sprite.groups = nil
			overlay.clear(p)
		end,
	})
	return p
end
function M.start()
	if plush then
		return
	end
	if #times > 0 then
		local current = duo.at(times, duo.clock())
		if current ~= scheduled then
			character = current
		end
		scheduled = current
	end
	local p = create(character)
	if not p then
		return
	end
	plush = p
	if p.source then
		ambient.listen(p)
	end
	if pair and p.source and not artwork.cirno and not artwork.reimu then
		p.peer = create(character == "cirno" and "reimu" or "cirno", p)
		p.duo, p.peer.duo = pair, pair
		p.walk = false
	end
	p.timer = uv.new_timer()
	local nextCheck = uv.now() + 10000
	local function refresh()
		if #times > 0 and uv.now() >= nextCheck then
			nextCheck = uv.now() + 10000
			local nextName = duo.at(times, duo.clock())
			if nextName ~= scheduled then
				scheduled = nextName
				M.select(nextName)
				return
			end
		end
		update(p)
		if p.peer then
			update(p.peer)
		end
	end
	api.nvim_create_autocmd("VimLeavePre", { group = p.group, callback = M.stop })
	refresh()
	-- A single outstanding tick avoids piling up callbacks during a build.
	local tick
	tick = vim.schedule_wrap(function()
		if plush ~= p then
			return
		end
		refresh()
		if plush ~= p then
			return
		end
		local now = uv.now()
		p.timer:start(pacing.delay(p, now), 0, tick)
	end)
	p.wake = function()
		if plush == p and p.timer:get_due_in() > 40 then
			p.timer:start(40, 0, tick)
		end
	end
	local wakeEvents = {
		"InsertCharPre",
		"VimResized",
		"CursorMoved",
		"CursorMovedI",
		"InsertEnter",
		"BufEnter",
		"FocusGained",
		"VimResume",
		"ColorScheme",
	}
	api.nvim_create_autocmd(wakeEvents, { group = p.group, callback = p.wake })
	p.timer:start(40, 0, tick)
end
function M.toggle()
	if plush then
		M.stop()
	else
		M.start()
	end
end
function M.select(name)
	assert(vim.tbl_contains(choices, name), "Unknown character")
	M.stop()
	character = name
	M.start()
end
function M.play(name)
	assert(vim.tbl_contains(actions, name), "Unknown Fumo animation")
	if not plush or not plush.sprite.frames then
		return
	end
	plush.wake()
	plush.action = nil
	if clips[name] then
		local clip = clips[name]
		plush.five = nil
		local now = uv.now()
		plush.tiltAt = nil
		plush.action, plush.since, plush.active, plush.until_ms = name, now, now, now + clip.ms * #clip.frames
		plush.clip = clip
	else
		anim.play(plush, name, uv.now())
	end
end

function M.setup(opts)
	opts = opts or {}
	assert(
		opts.renderer == nil
			or vim.tbl_contains({ "auto", "blocks", "kitty", "desktop", "sixel", "iterm2" }, opts.renderer),
		"Expected auto, blocks, kitty, desktop, sixel or iterm2"
	)
	local name = opts.character or "cirno"
	assert(
		opts.motion == nil or vim.tbl_contains({ "normal", "reduced", "off" }, opts.motion),
		"Expected normal, reduced or off"
	)
	local defaults = { classic = 28, chibi = 24, hd = 48 }
	local style = opts.variant or "classic"
	assert(defaults[style], "Expected classic, chibi or hd")
	local requested = sizing.parse(opts.size == nil and defaults[style] or opts.size)
	assert(opts.behavior == nil or opts.behavior == "peek", "Expected behavior peek")
	local names = { "cirno", "reimu" }
	for key, sprite in pairs(opts.artwork or {}) do
		assert(type(key) == "string" and key:match("^[%w_-]+$") and type(sprite) == "table", "Invalid artwork entry")
		if not vim.tbl_contains(names, key) then
			table.insert(names, key)
		end
	end
	assert(vim.tbl_contains(names, name), "Unknown character")
	local list = vim.deepcopy(defaultsActions)
	for key, clip in pairs(opts.animations or {}) do
		assert(
			type(key) == "string" and key:match("^[%w_-]+$") and not vim.tbl_contains(list, key),
			"Invalid or reserved animation name"
		)
		assert(
			type(clip) == "table"
				and type(clip.ms) == "number"
				and clip.ms >= 40
				and clip.ms <= 10000
				and type(clip.frames) == "table"
				and vim.islist(clip.frames)
				and #clip.frames > 0,
			"Invalid animation"
		)
		for _, id in ipairs(clip.frames) do
			assert(type(id) == "number" and id % 1 == 0 and id >= 1 and id <= 144, "Expected source frame 1–144")
		end
		table.insert(list, key)
	end
	assert(
		opts.sleep_ms == nil or (type(opts.sleep_ms) == "number" and opts.sleep_ms > 0),
		"Expected positive sleep_ms"
	)
	assert(opts.artwork == nil or type(opts.artwork) == "table", "Expected artwork table")
	local enabled, slots = duo.config(opts)
	assert(opts.music == nil or type(opts.music) == "table", "Expected music table")
	music = vim.deepcopy(opts.music or {})
	blush = ambient.config(opts)
	M.stop()
	pair, times = enabled, slots
	scheduled = #times > 0 and duo.at(times, duo.clock()) or nil
	character = scheduled or name
	choices, actions, clips = names, list, vim.deepcopy(opts.animations or {})
	renderer = opts.renderer or "auto"
	options = { interactive = opts.interactive, walk = opts.walk, avoid_code = opts.avoid_code }
	artwork = opts.artwork or {}
	size = requested
	variant = style
	greeting = opts.greeting ~= false
	mode = opts.motion or "normal"
	peek = opts.behavior == "peek"
	sleep_ms = opts.sleep_ms or 30000
	api.nvim_create_user_command("FumoToggle", M.toggle, {})
	api.nvim_create_user_command("FumoPlay", function(args)
		M.play(args.args)
	end, {
		nargs = 1,
		complete = function()
			return actions
		end,
	})
	api.nvim_create_user_command("FumoCharacter", function(args)
		M.select(args.args)
	end, {
		nargs = 1,
		complete = function()
			return choices
		end,
	})
	if opts.enabled ~= false then
		M.start()
	end
end
return M
