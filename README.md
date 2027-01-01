# fumo.nvim

Cirno and Reimu sit in the corner of Neovim or Neovide. They blink,
follow cursor movement, react to typing and searches, celebrate writes,
and fall asleep when you pause. Cirno has snowflakes and Reimu has sparkles.

The plugin uses 144 original frames per character in pure Lua. It needs
Neovim 0.10+ and a font with single-cell ▀ and ▄ glyphs. Use true color in
a terminal. No image protocol or external runtime tools are required.

## Demo

[![Cirno tilts her head beside Lua code in Neovim. Play the Kitty HD demo.](docs/demos/preview.png)](docs/demos/kitty.mp4)

Watch Cirno and Reimu tilt their heads when typing pauses, wave when clicked, and jump on save. Both clips are silent and run for 12 seconds.

- [Kitty HD (MP4)](docs/demos/kitty.mp4) renders the full 192 × 192 sprites with Kitty graphics.
- [Neovide fallback (MP4)](docs/demos/neovide.mp4) draws the same reactions with colored Unicode half-blocks.

## Quick start

[Configuration](#configuration) · [Commands and Lua API](#commands-and-lua-api) · [Reactions](#reactions) · [Builds](#builds-and-diagnostics) · [Custom artwork](#custom-artwork) · [Troubleshooting](#troubleshooting)

Install `vimlinuz/fumo.nvim` with your plugin manager. Once it is on
Neovim's runtime path, put this in `init.lua` to start with Cirno.

```lua
require("fumo").setup()
```

Alternatively, use this lazy.nvim spec in a plugin file. The spec names
the Lua module explicitly and lets lazy.nvim call setup.

```lua
return { "vimlinuz/fumo.nvim", main = "fumo", opts = {} }
```

Try `:FumoPlay tilt`, `:FumoCharacter reimu` and `:FumoPlay dance`.
Use `:FumoToggle` to hide or show the companion.

### Interactive example

Replace the minimal call with this example, or copy its table into `opts`.
Type a few letters, pause in Insert mode, then press Escape and click
the face to pet it. Drag to move it. Mouse input requires Neovim 0.11+
and `'mouse'` enabled for Normal mode.

```lua
require("fumo").setup({
  character = "reimu",
  variant = "hd",
  size = 36,
  behavior = "peek",
  interactive = true,
  avoid_code = true,
  sleep_ms = 60000,
})
```

From a checkout with Nix, try a clean session that sleeps after six
seconds of inactivity. The second command needs Kitty installed and
opens an interactive preview with walking enabled.

```sh
nix develop -c nvim --clean -i NONE --cmd 'set rtp^=.' \
  +'lua require("fumo").setup({sleep_ms=6000})'
nix develop -c kitty --config NONE nvim --clean -i NONE +'luafile scripts/layers-preview.lua'
```

## Configuration

All fields are optional. Each `setup(opts)` replaces the previous configuration,
including custom registrations. Character switches retain the current settings.

| Option            | Type              | Default                     | Values and behavior                                                                                                          |
| ----------------- | ----------------- | --------------------------- | ---------------------------------------------------------------------------------------------------------------------------- |
| `character`       | string            | `"cirno"`                   | `"cirno"`, `"reimu"` or a key from `artwork`.                                                                                |
| `enabled`         | boolean           | `true`                      | Start immediately. With `false`, commands are registered but the companion stays stopped until started, toggled or selected. |
| `variant`         | string            | `"classic"`                 | `"classic"`, `"chibi"` or `"hd"`. Sets the default size and text style.                                                      |
| `size`            | integer or string | classic 28, chibi 24, hd 48 | Requested width in editor columns, 12–96 inclusive. `"compact"` means 28 and `"full"` means 38 for every variant.            |
| `renderer`        | string            | `"auto"`                    | `"auto"`, `"blocks"`, `"kitty"`, `"desktop"`, `"sixel"` or `"iterm2"`. See [Rendering](#rendering).                          |
| `motion`          | string            | `"normal"`                  | `"normal"`, `"reduced"` or `"off"`. See [Motion](#motion).                                                                   |
| `behavior`        | string or nil     | `nil`                       | Omit for full height. The only string is `"peek"`, which crops the lower body at rest with normal motion.                    |
| `sleep_ms`        | number            | `30000`                     | Positive inactivity threshold in milliseconds. Short thresholds can preempt idle gestures.                                   |
| `greeting`        | boolean           | `true`                      | Wave once per module lifetime on the first eligible start with an attached UI and normal motion.                             |
| `interactive`     | boolean           | `false`                     | Enable Normal-mode left click and drag on the central hitbox.                                                                |
| `blush`, `music`  | table             | `{}`                        | [Repeated pets and playback](#repeated-pets-and-playback). Both disabled by default.                                         |
| `walk`            | boolean           | `false`                     | Walk along the bottom edge between reactions with normal motion and enough space.                                            |
| `avoid_code`      | boolean           | `false`                     | Prefer a less occupied corner when text overlaps the sprite.                                                                 |
| `artwork`         | table             | `{}`                        | Map names to [custom artwork](#custom-artwork), optionally replacing bundled characters.                                     |
| `animations`      | table             | `{}`                        | Map new action names to [frame sequences](#custom-animations) for bundled characters.                                        |
| `duo`, `schedule` | table             | `{}`                        | [Two companions or solo scheduling](#two-companions-and-solo-scheduling). Both disabled by default.                          |

### Size and position

Bundled sprites start at the bottom right of the editor. Height is half
the width rounded up. A width of 24 uses 12 rows. The sprite shrinks on
resize, hides if fewer than 12 columns fit and grows back when space returns.
There is no fixed corner, row, column or `position` setting.

- With `interactive = true`, an unmapped left click on the central area
  plays a wave. Dragging pins the sprite for this session until a restart
  or character switch. The plugin observes input after mappings and leaves
  scrolling and selection outside the hitbox alone.
- A pin overrides walking and code avoidance. Otherwise walking starts
  after about 9.5 seconds free of reactions, pauses for sleep and reactions,
  and waits between crossings. Code avoidance can redirect it to a corner.
  The estimates span visible splits and can miss folds, wrapped lines or virtual text.
- Cursor avoidance takes priority over all three. The sprite can move or
  hide temporarily, even when pinned. It never takes focus.

### Rendering

`"auto"` tries Kitty graphics only for `variant = "hd"`. `"kitty"` requests
the same graphics with any variant and retains that variant's size default.
Both fall back to the chosen text style if detection fails. `"blocks"`
always uses text, including the Neovide overlay where possible.

- **Kitty HD** uses 192 × 192 RGBA tiles scaled to the cell rectangle.
  Use Neovim 0.12+ with `nvim_ui_send`, a single direct local
  `xterm-kitty` TUI and readable plugin files. Detection checks Kitty window
  and process IDs and searches up to six parent processes. SSH, tmux,
  screen and Neovide use text. Kitty loads the PNG on first draw and
  updates the crop for each frame. The head pivots independently of the
  feet, with breathing and delayed hair and ribbon movement.
- **Text** uses colored half-blocks. Classic selects a 28-pixel source for
  requested widths up to 28 and a 38-pixel source above that. Chibi emphasizes
  eyes and compresses the silhouette. HD uses a 64 × 64 indexed source.
  Try `size = 64` for one HD source pixel per half-cell. Enlarging further
  magnifies those pixels. Fine gaze and particle details can disappear.
- **Neovide** uses virtual text and virtual lines when the sprite fits a
  single unambiguous viewport. Gaps leave code visible. Virtual lines can
  affect scrolling near the end of a file. Duplicate buffer views, wrapping
  or folds can cause a fallback to the nonfocusable float used in terminals.
  A float can obscure its whole rectangle. Colors refresh on `ColorScheme`.

### Motion

- `"normal"` enables movement and gestures. Idle shifts occur every 12 seconds
  before sleep. Cirno hops during the 2.88-second dance and Reimu sways and
  rebounds. Orbit traces a 3.1-second loop while the character faces forward.
- `"reduced"` holds one feedback pose per reaction, including a smile for music, an excited face for success and a blush for failed builds. It uses the first frame of custom clips and skips automatic travel, greeting, blinking, tilt, transitions, hobbies and Peek.
- `"off"` holds the resting pose even during manual playback. Cursor and
  code avoidance and manual repositioning still apply.

With `behavior = "peek"` and normal motion, activity reveals the sprite
over 400 ms. After 1.8 seconds at rest and once active clips finish,
it retreats to roughly 73% height. `FocusGained` and `VimResume` wake and
reveal it, with duplicate returns within 650 ms ignored. A fully visible
sprite dips first. Try `:doautocmd FocusGained` to simulate a return.

## Commands and Lua API

Call `local f = require("fumo")` and `f.setup()` before using the commands.
Use Tab completion for character and action names. Names are case-sensitive.

| Command                          | Lua                     | Effect                                                                                                                                           |
| -------------------------------- | ----------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------ |
| —                                | `f.setup(opts)`         | Apply the optional configuration table and register commands.                                                                                    |
| `:FumoToggle`                    | `f.toggle()`            | Stop or restart the selected character.                                                                                                          |
| —                                | `f.start()`, `f.stop()` | Start if stopped or release the timer, event handlers and display.                                                                               |
| `:FumoCharacter reimu`           | `f.select("reimu")`     | Restart with a registered character, even if hidden.                                                                                             |
| `:FumoPlay wave`                 | `f.play("wave")`        | Request a built-in or registered clip. Has no effect while stopped or using custom artwork.                                                      |
| —                                | `f.build(code)`         | Report a numeric build exit code for an active bundled character.                                                                                |
| `:lua =require("fumo").status()` | `f.status()`            | Return a table with `character` (string) and `renderer` (`"kitty"`, `"desktop"`, `"sixel"`, `"iterm2"`, `"overlay"`, `"blocks"` or `"stopped"`). |
| `:checkhealth fumo`              | —                       | Check renderer detection, glyph widths and bundled assets.                                                                                       |

## Reactions

Use any name below with `:FumoPlay` on a bundled character. Editor events
can interrupt playback. A manual clip does not perform its associated edit.

| Name                                                  | Automatic trigger or manual effect                                                                                                                                   |
| ----------------------------------------------------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `idle`                                                | At rest, blink every 2.4–4.8 seconds until sleep. Manual playback runs the idle row.                                                                                 |
| `left`, `right`                                       | Backward or forward `CursorMoved` events when another reaction is not busy.                                                                                          |
| `glance`                                              | Manual sideways look. During normal motion the eyes also track cursor movement briefly and glance occasionally at rest.                                              |
| `type`, `tilt`                                        | `InsertCharPre` triggers typing. Pause in Insert mode for 820 ms to tilt once. Typing resets the delay. Leaving Insert mode, losing focus or moving away cancels it. |
| `wave`                                                | Startup greeting or click to pet, when enabled.                                                                                                                      |
| `clap`, `stretch`                                     | Manual two-arm gestures.                                                                                                                                             |
| `smug`, `curious`, `embarrassed`, `sleepy`, `excited` | Manual expressions.                                                                                                                                                  |
| `read`, `tea`, `draw`, `nap`                          | Manual or automatic at 8.2 seconds idle, then every 5.3 seconds in order. Only starts if 3.6 seconds remain before sleep.                                            |
| `float`                                               | Manual hover with a contracting ground shadow.                                                                                                                       |
| `yank`                                                | `TextYankPost` with operator `y` shows blank paper. Register contents are never read.                                                                                |
| `save`                                                | `BufWritePost` celebrates a write.                                                                                                                                   |
| `error`                                               | New foreground diagnostic error or two observed decreases in the change number within 1.4 seconds. A counted undo may produce only one event.                        |
| `search`                                              | Opening or changing a `/` or `?` search command line.                                                                                                                |
| `sleep`                                               | Inactivity for `sleep_ms`. Manual playback is a short clip.                                                                                                          |
| `dance`, `faceplant`                                  | Successful or failed build respectively.                                                                                                                             |
| `orbit`                                               | Manual only. The characters travel in opposite directions.                                                                                                           |

Try `:FumoPlay read` followed by `:FumoPlay tea`. At normal motion the arms lower before changing props. A new reaction can skip the first few frames while an interrupted gesture or jump settles (up to 160 ms). Saves and dance hops compress on landing, and loose hair and ribbons trail changes of direction. These are precomputed poses with simple drawn props. Tiny text sizes lose shadow and expression detail. Animated gestures and automatic hobbies need normal motion.

## Builds and diagnostics

`:make` and `:lmake` (including their bang forms) use the shell exit code at
`QuickFixCmdPost`. Zero triggers a dance. Other codes trigger a 1.68-second
fall and recovery. Reduced motion holds an excited face on success and a blush on failure.
For a safe Unix demo in a scratch session, run `:setlocal makeprg=false`
and `:silent make!`, then repeat with `:setlocal makeprg=true`.
Try `:FumoPlay faceplant` and `:FumoPlay dance` without running a build.

The default Unix `2>&1| tee` pipeline can mask failures. During make only,
Fumo temporarily preserves the first exit status in Bash, Zsh and Fish,
or redirects to the quickfix file without live output in other shells.
Custom pipelines are left alone and must return the build's status.
A runner that does not use make can forward its numeric exit code once
on the main loop. This example runs make asynchronously after setup.

```lua
vim.system({ "make" }, vim.schedule_wrap(function(result)
  require("fumo").build(result.code)
end))
```

Diagnostic changes are tracked per buffer across namespaces. Only new
errors in the foreground trigger a shake. Identity uses start position,
message, code and source. Removing and reintroducing an error counts again.
Cursor movement, entering Insert mode, typing and entering a buffer wake
a sleeping character. Use `:FumoPlay sleep` for a short sleep clip.

## Custom artwork

Use `artwork[name]` to register a character or override `cirno` or `reimu`.
Names for artwork and animations must contain one or more letters, digits,
underscores or hyphens. Each artwork entry is a table with these fields.

| Field                    | Type     | Default and format                                                                            |
| ------------------------ | -------- | --------------------------------------------------------------------------------------------- |
| `palette`                | table    | Required. Map each used letter or digit to a `"#RRGGBB"` hex string. A dot is an empty pixel. |
| `idle`                   | string[] | Required. Exactly 22 rows of 19 ASCII pixels each.                                            |
| `blink`, `type`, `sleep` | string[] | Each defaults to `idle` and uses the same dimensions and palette.                             |

```lua
local rows = vim.fn["repeat"]({ string.rep(".", 19) }, 22)
for i = 7, 16 do rows[i] = ".....aaaaaaaaa....." end
local blink = vim.deepcopy(rows)
blink[11] = ".....a..aaa..a....."
require("fumo").setup({
  character = "tile",
  artwork = {
    tile = { palette = { a = "#78dfc2" }, idle = rows, blink = blink },
  },
})
```

Custom art uses a fixed 19 × 11 cell text float with cursor avoidance.
It ignores variant, size, renderer, Peek, greeting, walking, code avoidance
and mouse controls. Its blink lasts 200 ms starting 2.4 seconds into each
eight-second inactivity cycle. Typing shows `type` for about 200 ms.
Sleep uses `sleep_ms`. Motion off freezes the idle frame. Bundled event
clips, build reactions and named animations do not run on custom art.
Do not add `width`, `height` or `frames` to the sprite. An invalid sprite
can leave the selected character stopped with a warning.

See [sample frames](tests/pattern.lua) and [asset compilation and tests](CONTRIBUTING.md).

## Custom animations

Each `animations[name]` is a table. Built-in action names are reserved.
Both fields are required. These sequences use the bundled artwork only.

| Field    | Type      | Format                                                                                                                 |
| -------- | --------- | ---------------------------------------------------------------------------------------------------------------------- |
| `frames` | integer[] | Nonempty list of original sheet indices, 1–144 inclusive, counted left to right across each of nine rows of 16 frames. |
| `ms`     | number    | 40–10000 milliseconds per frame, inclusive.                                                                            |

```lua
local f = require("fumo")
f.setup({
  animations = {
    hello = { frames = { 49, 51, 53, 51, 49 }, ms = 120 },
  },
})
f.play("hello")
```

Run `:FumoPlay hello` to replay it. To combine examples, put both
`artwork` and `animations` in one setup call and select a bundled character
before playing the sequence.

## Troubleshooting

- **Unknown command** — Load the plugin and call `setup()` first.
  With lazy loading, make sure the plugin loads before the command runs.
- **Missing sprite** — Check `:lua =require("fumo").status()`. If stopped,
  try `:FumoCharacter cirno` with the default artwork. Otherwise move the
  cursor away, enlarge the grid and run `:checkhealth fumo`. The plugin
  hides if `▀` and `▄` together occupy anything other than two cells.
- **Unexpected blocks** — Use `variant = "hd"` in a direct local Kitty session
  and check [renderer requirements](#rendering). The health check reports
  capability separately from the active renderer. After changing clients or
  clearing Kitty graphics, toggle off and back on to repeat detection.
- **No reaction** — Check motion, custom overrides and the relevant option.
  For clicks, check `:set mouse?` and `:verbose nmap <LeftMouse>`. For
  missing build failures, check `:set shellpipe?` and the runner's exit status.

## Two companions and solo scheduling

Both modes are opt-in. With both enabled, duo takes precedence and ignores
the schedule. Use bundled artwork for duo. A custom character or an override
of either bundled sprite keeps the session solo.

```lua
require("fumo").setup({
  variant = "hd", size = 32, interactive = true,
  duo = { enabled = true, social = true, chase = true, sit = true, high_five = true },
})
```

Each duo option is boolean. Only `enabled` defaults to false. The partners
trade waves (`social`), chase during quiet periods (`chase`), sit together
instead of in opposite corners (`sit`), and high-five on successful builds
before dancing (`high_five`). Try `:lua require("fumo").build(0)`.
The selected character sits on the right and receives manual commands.
`status().partner` names the other character. Dragging either pins the pair.
Duo replaces solo walking, fits both sprites to the grid, hides below 27
columns and uses two nonfocusable floats for text clients, including Neovide.
Those floats can cover text. Set `avoid_code = true` to prefer clear corners.
Travel and coordinated gestures require normal motion.

For a solo companion, set local 24-hour start times. These are the defaults
when `schedule.enabled` is true. The latest slot wins, wrapping past midnight.
A manual selection lasts until the next character change. The running plugin
checks the clock every ten seconds, using the existing animation timer.

```lua
require("fumo").setup({
  schedule = { enabled = true, times = { ["06:00"] = "cirno", ["18:00"] = "reimu" } },
})
```

## Repeated pets and playback

```lua
require("fumo").setup({
  interactive = true,
  blush = { enabled = true, count = 3, window_ms = 2000, cooldown_ms = 4000 },
  music = { enabled = true, playerctl = false },
})
require("fumo").playback(true) -- false on pause or stop
```

Both `enabled` flags default to false. The positive integer blush defaults
above count clicks separately per companion. Drags never count. During the
cooldown, further pets have no effect. Music adds a quiet sway during idle
time and yields to other reactions. With music enabled, `playerctl` defaults
to true and subscribes to local playback status if installed. No audio,
track details or periodic queries are used. The example uses a boolean Lua
hook instead. Report playback again after switching characters or restarting
the plugin. Stopping Fumo releases the listener.

### Experimental Neovide X11 overlay

On Linux with X11, try the optional native helper in a clean checkout.

```sh
PATH="$(nix build .#fumo-x11 --no-link --print-out-paths)/bin:$PATH" \
  nix develop -c neovide -- --clean -i NONE --cmd 'set rtp^=.' \
  +'lua require("fumo").setup({variant="hd",renderer="desktop",size=24})'
```

The helper attaches a shaped child window to a direct Neovide parent using
its PID and X11 window class. It never requests focus and uses an empty
input region. The 192 × 192 sprite shrinks to fit smaller reservations.
The helper estimates cell positions from client dimensions, so padding,
DPI and the interaction hitbox can differ. Transparency is binary at the
edges. Each helper decodes a full atlas (about 47 MiB). This is an X11
prototype, confined to the editor window. Native Wayland and sessions
with `WAYLAND_DISPLAY` set use the regular text renderer. Missing helpers,
other clients and unsupported X11 windows also fall back. Check
`:lua =require("fumo").status()` after startup for `desktop`.

### Frame pacing

One timer serves both companions. Active gestures target 40 ms, breathing
in Kitty targets 80 ms, quiet text frames 220 ms and hidden grids 320 ms.
Input and resize events can shorten the next wait. Reduced motion uses
120–240 ms for static feedback. Manual dragging stays responsive in all modes.

### Experimental terminal graphics

Explicitly select one protocol in a direct local Neovim 0.12+ TUI.
Neither protocol is chosen by `auto`. Both use indexed 64 × 64 artwork
and reserve an opaque, nonfocusable rectangle to restore the text on
movement or stop. Use `renderer = "blocks"` if a terminal redraw hides
the image or the terminal has disabled inline images.

- `require("fumo").setup({ renderer = "sixel", size = 24 })` targets
  Foot with `TERM=foot` or `foot-extra`. Pixel scaling is 1× below 24
  columns, 2× from 24 and 3× from 36. Allow at least 6 × 12 pixels per
  cell. The sprite starts at the reservation's top left. The hitbox can
  differ from the drawn pixels, especially with large fonts.
- `require("fumo").setup({ renderer = "iterm2", size = 24 })` uses
  inline PNGs with `TERM_PROGRAM=iTerm.app` and an xterm-style TERM.
  The encoder and protocol framing have automated tests. Live iTerm2
  display and cleanup still need verification on macOS.

Other client identities, multiple UIs, SSH, tmux, screen, Neovide and
duo mode fall back to text at startup. The selected variant determines
the fallback style.
