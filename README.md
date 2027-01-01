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

## Try it

From the checkout, launch an isolated six-second sleep demo.

```sh
nix develop -c nvim --clean -i NONE --cmd 'set rtp^=.' \
  +'lua require("fumo").setup({sleep_ms=6000})'
```

For an installed Neovide, replace `nvim` with `neovide --`. Run
`:FumoPlay wave`, then `:FumoCharacter reimu` and `:FumoPlay save`.
Switch back with `:FumoCharacter cirno`. Use `:FumoToggle` to hide or show.

## Install

Add `vimlinuz/fumo.nvim` to your plugin manager and call
`require("fumo").setup()`. For example, with lazy.nvim the defaults are

```lua
{
  "vimlinuz/fumo.nvim",
  opts = {
    character = "cirno",
    variant = "classic",
    size = 28, -- width in columns, e.g. 24 for a 24 × 12 sprite
    enabled = true,
    sleep_ms = 30000,
  },
}
```

Set `enabled = false` to start hidden. Selecting a character shows it.
The Lua module exposes `select(name)`, `start()`, `stop()` and `toggle()`.

## Motion

```lua
require("fumo").setup({ character = "cirno", variant = "hd", size = 36, motion = "normal" })
```

Run `:FumoPlay dance` for a single 2.88-second routine. Cirno hops twice,
lands for 400 ms and hops back. Reimu leans slowly, rebounds, dips and
springs up with sparkles. Switch with `:FumoCharacter reimu`. Try
`:FumoPlay orbit` for a 3.1-second front-facing loop in opposite directions.
Both sequences use only the bundled artwork. Movement snaps to the cell
grid, travels at most four columns and shrinks when space is tight.

- `"normal"` adds brief typing and save reactions and an occasional shift
  after 12 seconds of inactivity. Successful builds also trigger a dance.
- `"reduced"` keeps frame reactions at a fixed position, disables Peek and
  substitutes a stationary wave for dance and orbit.
- `"off"` holds the first pose and disables Peek. Cursor avoidance remains active.

## Reactions

Preview an animation with `:FumoPlay` and the name in the first column.

| Animation       | Trigger                                         |
| --------------- | ----------------------------------------------- |
| `idle`          | Resting, with periodic blinks                   |
| `left`, `right` | Backward or forward cursor movement             |
| `wave`          | Manual greeting                                 |
| `orbit`         | Manual choreography                             |
| `dance`         | Successful build                                |
| `faceplant`     | Failed build, followed by recovery              |
| `save`          | Successful buffer write                         |
| `error`         | New diagnostic error in the foreground buffer   |
| `sleep`         | Inactivity for `sleep_ms`                       |
| `type`          | Inserting characters                            |
| `search`        | Opening or editing a forward or backward search |

The sprite never takes focus. It moves away from the cursor or hides when space
is tight. Terminal floats can obscure text in their rectangle. Neovide uses
an overlay where possible. Small particles simplify at low resolutions.

## Builds and diagnostics

`:make` and `:lmake` (including their bang forms) use the shell exit code at
`QuickFixCmdPost`. Zero triggers a dance. Other codes trigger a 1.68-second
fall and recovery. Reduced motion substitutes a wave or the error clip.
For a safe Unix demo in a scratch session, run `:setlocal makeprg=false`
and `:silent make!`, then repeat with `:setlocal makeprg=true`.
Try `:FumoPlay faceplant` and `:FumoPlay dance` without running a build.

The default Unix `2>&1| tee` pipeline can mask failures. During make only,
Fumo temporarily preserves the first exit status in Bash, Zsh and Fish,
or redirects to the quickfix file without live output in other shells.
Custom pipelines are left alone and must return the build's status.
A runner that does not use make can forward its numeric exit code once
on the main loop. For example, inside a Lua runner:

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

## Independent motion preview

From this checkout with Kitty installed, launch a clean Neovim session.

```sh
nix develop -c kitty --config NONE nvim --clean -i NONE +'luafile scripts/layers-preview.lua'
```

Watch the collar during `:FumoPlay tilt`. The head pivots at the neck and
the feet stay planted. Kitty plays 192 × 192 tiles precomposed from separate
head and torso masks. In the breathing loop Cirno makes two small head
movements per breath and Reimu makes one slower sway. Hair and ribbons trail
the head, then settle after a tilt. The supplied sheets only show the front,
so `:FumoPlay orbit` moves around a circle while facing forward.

In the preview, click the face to pet, drag it to pin a position, or switch
with `:FumoCharacter reimu` to clear the pin. Try `yy`, two quick undos,
`:FumoPlay glance`, and `:checkhealth fumo`. Exit with `:qa!`.

```lua
require("fumo").setup({
  variant = "hd",
  renderer = "auto",
  greeting = true,
  interactive = true,
  walk = true,
  avoid_code = true,
})
```

- `renderer = "auto"` selects local Kitty graphics for HD. `"blocks"`
  forces the text renderer. `"kitty"` requests graphics even with another
  variant, subject to the same safety checks. Unsupported clients fall back
  to the selected text style. Inspect `require("fumo").status()` for the
  active character and renderer. Neovide 0.17.7 exposes a grid UI without
  a native image endpoint. It uses the overlay or float, with simpler tilts
  and blinks. Fine gaze shifts can disappear at small sizes. Partial blocks
  pick up the Normal background again when colors change.
- The first visible bundled character waves once per module lifetime.
  Disable with `greeting = false`. After a cursor move the eyes briefly
  look toward the cursor in one of eight directions. Idle glances are
  more frequent for Cirno. Reduced motion skips these automatic gestures,
  breathing, tilts and walking. Motion off freezes the sprite.
- Two observed decreases in the buffer change number within 1.4 seconds
  trigger confusion. A single counted undo may produce only one event.
  `TextYankPost` checks only the operator. The paper in `:FumoPlay yank`
  is a fixed blank illustration. The plugin never requests register contents.
- `interactive`, `walk` and `avoid_code` default to false. Mouse controls
  need Neovim 0.11+ with mouse input enabled. They handle plain normal-mode
  left presses in the central hitbox after mappings, leaving wheel events,
  selection and existing mappings alone. Dragging takes priority over
  walking and code avoidance. Toggling resets the pin.
- Walking starts after 9.5 seconds between reactions and follows the bottom
  edge until interrupted. Code avoidance compares estimated visible line
  extents across splits and picks a less occupied corner. It can still
  overlap wrapped lines, folds, virtual text or dense code. Cursor avoidance
  takes priority, even after a drag.

## Extend the companion

Register a named 19 × 22 pixel character with an optional alternate pose.

```lua
local dots = string.rep(".", 19)
local rows = vim.fn["repeat"]({ dots }, 22)
for i = 7, 16 do rows[i] = ".....aaaaaaaaa....." end
local blink = vim.deepcopy(rows)
blink[11] = ".....a..aaa..a....."
require("fumo").setup({
  artwork = { tile = { palette = { a = "#78dfc2" }, idle = rows, blink = blink } },
  character = "tile",
  animations = { hello = { frames = { 49, 51, 53, 51, 49 }, ms = 120 } },
})
require("fumo").select("cirno")
require("fumo").play("hello")
```

Custom characters use the small text format described below. Custom named
sequences play on either bundled character with `:FumoPlay hello` or the
Lua API. Pick a unique identifier and one or more original sheet indices
from 1 to 144 in row-major order. Each frame lasts 40–10000 ms. New editor
reactions may interrupt a clip.

## Custom frames

Optional `artwork.cirno` and `artwork.reimu` overrides still accept the
smaller 19 × 22 pixel format. Each override needs a `palette` and an `idle`
frame. Optional `blink`, `type` and `sleep` frames fall back to idle.
Use 22 strings of 19 ASCII characters per frame. Dots mark empty pixels.
Map letters or digits to colors such as `{ a = "#78dfc2" }`.
See [the test patterns](tests/pattern.lua) for an example.

See [CONTRIBUTING.md](CONTRIBUTING.md) for tests and asset compilation.

## Combine style and behavior

```lua
require("fumo").setup({
  character = "reimu",
  variant = "chibi",
  behavior = "peek",
  size = 24,
})
```

Choose `classic`, `chibi` or `hd`. Omit `size` to use the style default of
28, 24 or 48 columns respectively. Use `size = 38` with `classic` to match
the original release. Character switching keeps these choices.

## Size

Use `require("fumo").setup({ size = 24 })` to request a 24-column sprite.
Widths from 12 through 96 are accepted. Height rounds up to half the width.
The sprite shrinks to fit and hides below 12 columns, restoring the requested
size when space returns. The aliases `"compact"` and `"full"` request 28 and
38 columns. Custom artwork retains its original dimensions.

## HD

```lua
require("fumo").setup({ variant = "hd", size = 48 })
```

From the checkout, launch a clean Kitty preview with all three reactions enabled.

```sh
nix develop -c kitty --config NONE nvim --clean -i NONE +'luafile scripts/preview.lua'
```

Type a few letters and pause in Insert mode. After 820 ms the head tilts once and settles back. Typing again restarts the delay. Leaving Insert mode cancels the tilt. Try `:FumoPlay type` for the same sequence or `:FumoCharacter reimu` to switch. Both bundled characters blink after 2.4–4.8 seconds at rest and repeat until sleep. Reduced motion keeps blinking but skips tilts and Peek.

HD defaults to 48 columns. Local Kitty with Neovim 0.12+ can display the
original 192 × 192 RGBA tiles. The plugin checks for one attached Kitty TUI
and a matching local Kitty ancestor before sending any graphics commands.
It loads a metadata-stripped PNG once per selection and updates the same
[Kitty placement](https://sw.kovidgoyal.net/kitty/graphics-protocol/)
with each source crop. The image scales to the requested cell rectangle.
Use a direct local session with access to the plugin files.

Neovide, SSH, tmux, screen and unrecognized clients use a 64 × 64 indexed
half-block source. Try `size = 64` for one source pixel per half-cell.
Larger sizes magnify the available detail. Custom art keeps its existing
renderer. Switching clients while attached or clearing Kitty's graphics
cache may require toggling off and on again.

## Chibi

```lua
require("fumo").setup({ variant = "chibi", size = 24 })
```

Chibi defaults to 24 × 12 cells. It keeps the central pixels of the compact
face, brightens eye highlights and compresses the borders and feet.

## Peek

```lua
require("fumo").setup({ behavior = "peek", size = 24 })
```

With normal motion, returning to Neovim wakes the plush and reveals it again. `FocusGained` and `VimResume` within 650 ms count as one return. Try `:doautocmd FocusGained` if your terminal does not report focus.

The face stays above the status line. The sprite rises over 400 ms after
activity and retreats after 1.8 seconds of rest. Peek uses the normal
28-column default with the classic variant. Omit `behavior` for a stationary
sprite. Peek works with all three bundled styles and clips the lower body
without stretching the image.

## Neovide overlay

In a single unobstructed Neovide viewport the bundled sprites use temporary
virtual text over occupied cells and virtual lines below the end of the file.
This avoids a separate shadowed grid and keeps code visible in gaps. Toggling
off clears the decorations. Virtual lines can affect scrolling near the end of
the file. Ambiguous layouts such as wraps, folds and duplicate views, custom
sprites and terminal Neovim retain the floating window fallback.
