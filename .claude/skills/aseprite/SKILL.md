---
name: aseprite
description: Create, edit, inspect or export Aseprite sprites and animations (.aseprite, .ase, sprite sheets, tilesets, palettes, pixel art).
---

# Aseprite

The commands below use two variables. Set them in each shell command that needs them, since they do not persist:

```bash
ASE=/Applications/Aseprite.app/Contents/MacOS/aseprite
SKILL=<base directory of this skill>
```

Call the executable by this path: through a symlink it crashes with `gui.xml was not found`.

Read the matching file before a task that involves:

- [animation.md](animation.md): several frames, tags, durations, GIF.
- [game-assets.md](game-assets.md): sprite sheets with JSON, slices, tilesets and tilemaps.
- [palettes.md](palettes.md): imposed palette, indexed mode, color replacement, conversion of an image to pixel art.

## Create

Follow the folders the project already uses for its sprites and their scripts. Without any, use `sprites/` and `scripts/` at its root.

1. Write a Lua script `<scripts>/<name>.lua` that builds the sprite and saves it to `app.params["out"]`.
2. Run it:
   ```bash
   "$ASE" -b --script-param out="$PWD/<sprites>/<name>.aseprite" --script <scripts>/<name>.lua
   ```
3. Preview it (see below), fix the script and repeat until the drawing looks right.

## Preview

Export to a temporary directory, then read the PNG:

```bash
"$ASE" -b --script-param file=<sprite> --script-param out=<tmp>/preview.png --script "$SKILL/scripts/preview.lua"
```

The scale adapts to the sprite, and an animation gives one sheet of up to 12 frames spread over its length. Optional parameters, each with its own `--script-param`:

- `frames=1,5,9-12` or `tag=<name>`: the frames to show, numbered from 1.
- `crop=x,y,width,height`: a region, in sprite pixels. Use it to check details on a large sprite.
- `scale=<integer>` and `columns=<integer>`: replace the automatic values.

## Inspect

```bash
"$ASE" -b --script-param file=<sprite> --script "$SKILL/scripts/inspect.lua"
```

It prints the size, color mode, durations, layers, tags, slices, tilesets and palette.

## Edit an existing sprite

The user may have retouched it by hand: do not run its creation script again, it would overwrite the retouches. Inspect it, then change only what is asked with a one-off script in a temporary directory:

```lua
local sprite = app.open(app.params["file"])
if not sprite then error("Cannot open " .. app.params["file"]) end

local function findLayer(layers, name)
  for _, layer in ipairs(layers) do
    if layer.name == name then return layer end
    local nested = layer.isGroup and findLayer(layer.layers, name)
    if nested then return nested end
  end
end

local layer = findLayer(sprite.layers, "outline") or error("No such layer")
local cel = layer:cel(1) or error("No cel in this frame")
local image = Image(sprite.spec)
image:drawImage(cel.image, cel.position)
image:drawPixel(4, 7, Color{ r = 42, g = 26, b = 62 })
cel.image, cel.position = image, Point(0, 0)
sprite:saveAs(app.params["out"])
```

The full-size `image` matters: a cel can be smaller than the sprite, and its pixels are then relative to `cel.position`. This does not apply to a tilemap layer, whose image holds tile indices.

Save to a temporary file first, preview it, then replace the original.

## Pitfalls

- Aseprite ignores many errors and still exits with 0: a missing sprite or palette, or an unknown layer or tag (it then exports everything). Check the output, not the exit code. Only a Lua error gives a non-zero code.
- Options apply in order. `--script-param` goes before `--script`, and `--scale` before `--save-as`. Filters (`--layer`, `--tag`, `--frame-range`) and `--list-*` go before the sprite.
- `--crop` counts in final pixels, after `--scale`.
- Frames start at 1 in Lua and in the interface, at 0 in `--frame-range` and in the exported JSON.
- `--save-as x.png` on an animation writes one file per frame.
- `Image:getPixel` outside of the image returns opaque white: check the bounds first. `drawPixel` outside of it does nothing.
- `dofile` looks for a relative path in the current directory first, then next to the script: a file with the same name in the current directory wins.

## Drawing

- Limit the palette, with 3 to 5 shades per material, and shift the hue between shades instead of only changing the brightness.
- Choose one light source and keep it for the whole sprite.
- On the lit side, color the outline with a dark shade of the material it surrounds, and keep the darkest color for the shadow side and the overlaps.
- Put separate parts (outline, fill, highlights) on named layers so that they stay easy to retouch.

## Reference

- Lua API: https://github.com/aseprite/api
- Command line: https://github.com/aseprite/docs/blob/main/cli.md
