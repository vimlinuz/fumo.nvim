Restore the optional Codex skills with `nix develop -c skills install --frozen-lockfile`. Run `nix fmt` and `nix flake check` before committing.

## Rebuild bundled frames

Keep the original PNGs outside the checkout. Each source is a 3072 × 1728
RGBA sheet of 16 × 9 frames. With the two supplied files in order, run

```sh
nix develop -c nvim --clean -i NONE -l scripts/compile.lua cirno.png reimu.png
```

The development shell supplies ImageMagick for decoding. Each generated
text file starts with a palette, then one line per frame in row-major order.
Each 192 × 192 tile keeps a fixed origin. The full version removes a one-pixel
outer margin and samples 5 × 5 blocks to produce 38 × 38 pixels.
The compact version samples 7 × 7 blocks with two transparent pixels of padding per side. It keeps the same palette and emphasizes paired, open irises detected in the source.
The HD version samples 3 × 3 blocks for 64 × 64 fallback frames and exports metadata-stripped RGBA PNGs for local Kitty.
The first nine rows of each PNG reproduce the source exactly. A tenth row stores eight progressive neck rotations derived from the resting frame, with the seated body held in place, followed by eight faceplant steps. Rows 11–14 contain the breathing loop, gaze, paper grab and damped settling poses. The source atlas stays 16 columns wide.
Rows 15–21 add 112 poses compiled by `scripts/poses.lua`. The matching `-poses.txt` files use the same palette as the source frames and load on demand.

Source SHA-256 values

- Cirno `43cd1e273d62610d5c62b338ae72b21ec768e6d20a840f37174308e5b4d2ce26`
- Reimu `55674e3e639f19012af61db6548576eabb8ff1069fafbbe37dd602d86809ae9b`

## Lint

Run `nix develop -c fumo-lint` from the repository root. Luacheck checks the plugin, asset scripts and tests against LuaJIT with the Neovim `vim` global. Statix and deadnix check the Nix files. Cppcheck checks the optional X11 helper. `nix flake check` runs the same lint and formatting checks on the Git source, so stage new files first.

## Test

```sh
nix develop -c bash -ec 'for suite in frames animation bundled events smoke size redraw overlay chibi peek hd kitty motion reactions activity diagnostics faceplant build layers personality renderer interaction extensions poses duo ambient pacing desktop terminal; do
  nvim --clean --headless -i NONE -l "tests/$suite.lua"
done'
```

The smoke test deliberately passes two invalid custom overrides to exercise
validation. The default bundled characters should load without warnings.
