# Game assets

`$ASE` and `$SKILL` are defined in [SKILL.md](SKILL.md). Look first at how the game loads its assets (engine, frame names, padding, JSON format) and follow it.

## Sprite sheet

```bash
"$ASE" -b --list-tags --list-slices <sprite> \
  --sheet-type packed --shape-padding 2 --filename-format '{tag}-{tagframe}' \
  --sheet <name>.png --data <name>.json --format json-array
```

- `--sheet-type`: `horizontal`, `vertical`, `rows` (with `--sheet-columns`), `columns` (with `--sheet-rows`) or `packed`.
- `--format`: `json-array` or `json-hash` (the default, with the frame name as key).
- `--list-tags` and `--list-slices` add `frameTags` and `slices` to `meta`. Without them, the JSON has only frames.
- `--trim` removes the empty borders of each frame, and `spriteSourceSize` gives the offset to restore. Use it only if the game reads that offset.
- `--extrude` duplicates the border pixels, against color bleeding between neighbors.
- `--split-layers` with `{layer}` in `--filename-format` gives one image per layer and frame.
- Export at scale 1, the game does the scaling.
- Without `--data`, the JSON goes to the standard output.

## Slices

A slice names a region, with an optional pivot and an optional center (the stretchable part of a 9-slice). Both are relative to the slice:

```lua
local slice = sprite:newSlice(Rectangle(2, 2, 12, 12))
slice.name = "panel"
slice.center = Rectangle(4, 4, 4, 4)
slice.pivot = Point(6, 11)
```

```bash
"$ASE" -b --frame-range 0,0 --slice panel <sprite> --save-as panel.png
"$ASE" -b --frame-range 0,0 --split-slices <sprite> --save-as "{slice}.png"
```

## Tileset and tilemap

A tilemap layer places tiles from its tileset. Tile 0 is always the empty tile:

```lua
local TILE = 16
local sprite = Sprite(TILE * 8, TILE * 6)
sprite.gridBounds = Rectangle(0, 0, TILE, TILE)
app.command.NewLayer{ name = "ground", tilemap = true, gridBounds = sprite.gridBounds }
local layer = app.layer
layer.tileset.name = "terrain"

local grass = sprite:newTile(layer.tileset) -- index 1
grass.image = drawGrass() -- a TILE x TILE image

local map = Image(8, 6, ColorMode.TILEMAP) -- size in tiles
map:drawPixel(0, 0, app.pixelColor.tile(1, 0)) -- tile index, flip flags
sprite:newCel(layer, 1, map, Point(0, 0))
```

To turn a flat image into a tilemap, with identical tiles merged:

```lua
sprite.gridBounds = Rectangle(0, 0, TILE, TILE)
app.layer = sprite.layers[1]
app.command.ConvertLayer{ to = "tilemap" }
```

Export the tiles (tile 0 included, so tile N is at position N):

```bash
"$ASE" -b --export-tileset <sprite> --sheet-type rows --sheet-columns 8 --sheet <name>.png --data <name>.json
```

To check that a tile repeats without a visible seam, preview a map that places it next to itself.
