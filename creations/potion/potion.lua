local SIZE = 32
local LIQUID_TOP = 18

local function hex(value)
  return Color{ r = (value >> 16) & 255, g = (value >> 8) & 255, b = value & 255 }
end

local colors = {
  outline = hex(0x2a1a3e),
  glassDark = hex(0x7fa6c9),
  glass = hex(0xb4d8e7),
  liquid = { hex(0xff9ec4), hex(0xf2549b), hex(0xc42e8c), hex(0x7d2378) },
  surface = hex(0xffc9dc),
  cork = { hex(0xe3a868), hex(0xb9743f), hex(0x80452f) },
  shine = hex(0xffffff),
}

local function isBody(x, y)
  return (x - 15.5) ^ 2 + (y - 20) ^ 2 <= 10.2 ^ 2
end

local function isNeck(x, y)
  return x >= 12 and x <= 19 and y >= 7 and y <= 13
end

local function isLip(x, y)
  return x >= 11 and x <= 20 and y >= 6 and y <= 8
end

local function isCork(x, y)
  return x >= 12 and x <= 19 and y >= 2 and y <= 6
end

local function isBottle(x, y)
  return isBody(x, y) or isNeck(x, y) or isLip(x, y)
end

local function isEdge(isInside, x, y)
  return isInside(x, y)
    and not (isInside(x - 1, y) and isInside(x + 1, y) and isInside(x, y - 1) and isInside(x, y + 1))
end

local function liquidColor(x, y)
  if y == LIQUID_TOP then return colors.surface end
  local distanceToLight = math.sqrt((x - 11.5) ^ 2 + (y - 19) ^ 2)
  if distanceToLight < 3.5 then return colors.liquid[1] end
  if distanceToLight < 8 then return colors.liquid[2] end
  if distanceToLight < 11.5 then return colors.liquid[3] end
  return colors.liquid[4]
end

local function corkColor(x)
  if x <= 14 then return colors.cork[1] end
  if x <= 16 then return colors.cork[2] end
  return colors.cork[3]
end

local sprite = Sprite(SIZE, SIZE)

local function paintLayer(layer, name, colorAt)
  layer.name = name
  local image = Image(SIZE, SIZE)
  for y = 0, SIZE - 1 do
    for x = 0, SIZE - 1 do
      local color = colorAt(x, y)
      if color then image:drawPixel(x, y, color) end
    end
  end
  sprite:newCel(layer, 1, image, Point(0, 0))
end

paintLayer(sprite.layers[1], "cork", function(x, y)
  if isCork(x, y) then return corkColor(x) end
end)

paintLayer(sprite:newLayer(), "glass", function(x, y)
  if not isBottle(x, y) then return nil end
  return x >= 18 and colors.glassDark or colors.glass
end)

paintLayer(sprite:newLayer(), "liquid", function(x, y)
  if isBody(x, y) and y >= LIQUID_TOP then return liquidColor(x, y) end
end)

paintLayer(sprite:newLayer(), "outline", function(x, y)
  if isEdge(isBottle, x, y) then return colors.outline end
  if isEdge(isCork, x, y) and not isBottle(x, y) then return colors.outline end
end)

local shinePixels = {
  { 9, 15 }, { 10, 14 }, { 8, 16 }, { 9, 16 }, { 14, 9 }, { 14, 10 }, { 14, 11 },
  { 17, 22 }, { 14, 25 }, { 19, 25 }, { 20, 20 },
}

paintLayer(sprite:newLayer(), "shine", function(x, y)
  for _, pixel in ipairs(shinePixels) do
    if pixel[1] == x and pixel[2] == y then return colors.shine end
  end
end)

sprite:saveAs(app.params["out"])
