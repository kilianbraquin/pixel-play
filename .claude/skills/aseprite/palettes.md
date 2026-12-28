# Palettes and colors

`$ASE` and `$SKILL` are defined in [SKILL.md](SKILL.md).

## Transparent index

In indexed mode, one palette index means transparent (`sprite.transparentColor`, 0 by default), whatever its color. When a sprite has transparent pixels, put a placeholder color first in the palette. Without it, the first real color is lost: its pixels take the nearest other color.

## Impose a palette

`.gpl`, `.hex` (one `rrggbb` per line), `.png` and `.aseprite` files work as palettes:

```bash
"$ASE" -b <sprite> --palette <palette.hex> --color-mode indexed --save-as <out.aseprite>
```

- `--palette` alone does not change the pixels of an RGB sprite: `--color-mode indexed` moves them to the nearest colors.
- For gradients, add `--dithering-algorithm ordered --dithering-matrix bayer4x4` before `--color-mode`. Avoid it on small sprites, where it looks like noise.

To save the palette of a sprite, in the format given by the extension:

```lua
app.open(app.params["file"]).palettes[1]:saveAs(app.params["out"])
```

## Draw in indexed mode

```lua
local sprite = Sprite(32, 32, ColorMode.INDEXED)
local palette = Palette(#colors + 1)
palette:setColor(0, Color{ r = 0, g = 0, b = 0, a = 0 })
for index, color in ipairs(colors) do palette:setColor(index, color) end
sprite:setPalette(palette)

local image = Image(sprite.spec)
image:drawPixel(4, 7, 2) -- a palette index
```

Prefer RGB unless the target needs indexed colors or the user wants to recolor the sprite through its palette.

## Replace a color

`app.command.ReplaceColor` changes only the active layer. To change the whole RGB sprite:

```lua
local from, to = Color{ r = 232, g = 57, b = 63 }.rgbaPixel, Color{ r = 63, g = 134, b = 240 }.rgbaPixel

local function replaceInLayers(layers)
  for _, layer in ipairs(layers) do
    if layer.isGroup then
      replaceInLayers(layer.layers)
    elseif not layer.isTilemap then
      for _, cel in ipairs(layer.cels) do
        local image = cel.image:clone()
        for pixel in image:pixels() do
          if pixel() == from then pixel(to) end
        end
        cel.image = image
      end
    end
  end
end

replaceInLayers(sprite.layers)
```

In indexed mode, change the palette entry instead: `sprite.palettes[1]:setColor(index, color)`.

## Convert an image to pixel art

Reduce the size, then the number of colors, and save as `.aseprite`:

```bash
"$ASE" -b <image.png> --scale 0.125 --save-as <tmp>/small.png
```

```lua
local sprite = app.open(app.params["file"])
app.command.ColorQuantization{ ui = false, maxColors = 16, withAlpha = true }
app.command.ChangePixelFormat{ format = "indexed", dithering = "none" }
sprite:saveAs(app.params["out"])
```

This is only a base: outlines and small details (eyes, hands, text) need to be redrawn. If the image is only a reference, draw from scratch instead.
