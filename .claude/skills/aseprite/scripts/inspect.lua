local path = app.params["file"]
local sprite = path and app.open(path)
if not sprite then error("Cannot open file: " .. tostring(path)) end

local colorModeNames = { [ColorMode.RGB] = "rgb", [ColorMode.GRAY] = "grayscale", [ColorMode.INDEXED] = "indexed" }

local function describeRectangle(rectangle)
  return ("%d,%d,%d,%d"):format(rectangle.x, rectangle.y, rectangle.width, rectangle.height)
end

local function layerKind(layer)
  if layer.isGroup then return "group" end
  return layer.isTilemap and "tilemap" or "layer"
end

local function printLayers(layers, indent)
  for _, layer in ipairs(layers) do
    local details = { ("%s%s %q"):format(indent, layerKind(layer), layer.name) }
    if not layer.isGroup then details[#details + 1] = #layer.cels .. " cels" end
    if layer.isTilemap then details[#details + 1] = ("tileset %q"):format(layer.tileset.name) end
    if not layer.isVisible then details[#details + 1] = "hidden" end
    if not layer.isEditable then details[#details + 1] = "locked" end
    if layer.opacity and layer.opacity < 255 then details[#details + 1] = "opacity " .. layer.opacity end
    print(table.concat(details, ", "))
    if layer.isGroup then printLayers(layer.layers, indent .. "  ") end
  end
end

local function printDurations()
  local first = 1
  for index = 1, #sprite.frames do
    local milliseconds = math.floor(sprite.frames[index].duration * 1000 + 0.5)
    local next = sprite.frames[index + 1]
    if not next or math.floor(next.duration * 1000 + 0.5) ~= milliseconds then
      print(("frames %d-%d: %d ms each"):format(first, index, milliseconds))
      first = index + 1
    end
  end
end

local function printPalette()
  local palette, colors = sprite.palettes[1], {}
  for index = 0, #palette - 1 do
    local color = palette:getColor(index)
    colors[#colors + 1] = ("%02x%02x%02x"):format(color.red, color.green, color.blue)
  end
  print(("palette, %d colors: %s"):format(#palette, table.concat(colors, " ")))
end

print(("%dx%d, %s, %d frames"):format(sprite.width, sprite.height, colorModeNames[sprite.colorMode], #sprite.frames))
printDurations()
print("layers, bottom to top:")
printLayers(sprite.layers, "  ")
for _, tag in ipairs(sprite.tags) do
  print(("tag %q: frames %d-%d"):format(tag.name, tag.fromFrame.frameNumber, tag.toFrame.frameNumber))
end
for _, slice in ipairs(sprite.slices) do
  local pivot = slice.pivot and (", pivot %d,%d"):format(slice.pivot.x, slice.pivot.y) or ""
  local center = slice.center and ", center " .. describeRectangle(slice.center) or ""
  print(("slice %q: %s%s%s"):format(slice.name, describeRectangle(slice.bounds), center, pivot))
end
for _, tileset in ipairs(sprite.tilesets) do
  local size = tileset.grid.tileSize
  print(("tileset %q: %d tiles of %dx%d"):format(tileset.name, #tileset, size.width, size.height))
end
printPalette()
