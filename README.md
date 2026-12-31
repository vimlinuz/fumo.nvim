# fumo.nvim

A pure Lua renderer for Neovim 0.10+ and Neovide. It draws colored Unicode
half-blocks in a nonfocusable float, moves away from the cursor and hides
when space is tight. Use a true-color terminal and a font with single-cell
▀ and ▄ glyphs.

**No character artwork is bundled.** The two supported slots are `cirno`
and `reimu`. Selecting a slot with missing or malformed artwork closes the
float and shows a warning. No timer runs until valid artwork is available.

## Try the renderer

From the checkout, run this isolated demo with geometric test patterns.

```sh
nix develop -c nvim --clean -i NONE --cmd 'set rtp^=.' \
  +'lua require("fumo").setup({artwork=dofile("tests/pattern.lua"), sleep_ms=6000})'
```

For an installed Neovide, replace `nvim` with `neovide --` in that command.
Try `:FumoCharacter reimu` for mint stripes and `:FumoCharacter cirno` for
peach. Type to lift the pattern, pause for a blink and wait six seconds
for it to settle lower. Use `:FumoToggle` to hide or show it.

## Configure

Add `vimlinuz/fumo.nvim` with your plugin manager, then call this once.

```lua
require("fumo").setup({
  character = "cirno",
  enabled = true,
  sleep_ms = 30000,
  artwork = {}, -- supply your own frames here
})
```

Set `artwork.cirno` and `artwork.reimu` to tables containing a `palette`
and an `idle` frame. Optional `blink`, `type` and `sleep` frames fall back
to idle. Each frame is a list of 22 strings, each 19 ASCII characters
wide. Use dots for empty pixels and letters or digits as palette keys.
A palette maps each key to a hex color such as `{ a = "#78dfc2" }`.
See [the test patterns](tests/pattern.lua) for a complete example.

Setting `enabled = false` defers startup. Selecting a character starts it
even when hidden. The Lua module also exposes `select(name)`, `start()`,
`stop()` and `toggle()`. The float can obscure text in its 19 × 11 cells.
Position and animation update every 100 ms.

## Development

Run `nix develop -c nvim --clean --headless -i NONE -l tests/smoke.lua`.
The missing-art warnings are expected. See [CONTRIBUTING.md](CONTRIBUTING.md)
for formatting and skill restoration.
