local MAX_WIDTH, MAX_HEIGHT = 1400, 1400
local MAX_AUTOMATIC_SCALE = 16
local MAX_SAMPLED_FRAMES = 12
local GAP = 4
local BACKDROP = Color{ r = 128, g = 128, b = 128 }

local params = app.params
local sprite = params["file"] and app.open(params["file"])
if not sprite then error("Cannot open file: " .. tostring(params["file"])) end
if not params["out"] then error("Missing parameter: out") end

local function sampleFrames(first, last)
  local count = math.min(MAX_SAMPLED_FRAMES, last - first + 1)
  local frames = {}
  for index = 0, count - 1 do
    frames[#frames + 1] = count == 1 and first or first + math.floor(index * (last - first) / (count - 1) + 0.5)
  end
  return frames
end

local function parseFrames(text)
  local frames = {}
  for part in text:gmatch("[^,]+") do
    local first, last = part:match("^(%d+)%-(%d+)$")
    first = tonumber(first or part)
    last = tonumber(last) or first
    if not first or first < 1 or last > #sprite.frames then
      error(("Invalid frames %q: the sprite has frames 1-%d"):format(part, #sprite.frames))
    end
    for frame = first, last do frames[#frames + 1] = frame end
  end
  return frames
end

local function framesOfTag(name)
  for _, tag in ipairs(sprite.tags) do
    if tag.name == name then return sampleFrames(tag.fromFrame.frameNumber, tag.toFrame.frameNumber) end
  end
  error("No tag named " .. name)
end

local function parseCrop(text)
  local x, y, width, height = text:match("^(%d+),(%d+),(%d+),(%d+)$")
  if not x then error("Invalid crop, expected x,y,width,height: " .. text) end
  return Rectangle(tonumber(x), tonumber(y), tonumber(width), tonumber(height))
end

local function selectFrames()
  if params["frames"] then return parseFrames(params["frames"]) end
  if params["tag"] then return framesOfTag(params["tag"]) end
  return sampleFrames(1, #sprite.frames)
end

local frames = selectFrames()
local crop = params["crop"] and parseCrop(params["crop"]) or sprite.bounds
local columns = tonumber(params["columns"]) or math.min(#frames, math.max(1, math.ceil(math.sqrt(#frames * crop.height / crop.width))))
local rows = math.ceil(#frames / columns)
local function automaticScale()
  local horizontal = (MAX_WIDTH - (columns + 1) * GAP) // (columns * crop.width)
  local vertical = (MAX_HEIGHT - (rows + 1) * GAP) // (rows * crop.height)
  return math.max(1, math.min(horizontal, vertical, MAX_AUTOMATIC_SCALE))
end
local scale = tonumber(params["scale"]) or automaticScale()
local cellWidth, cellHeight = crop.width * scale, crop.height * scale

local sheet = Image(columns * (cellWidth + GAP) + GAP, rows * (cellHeight + GAP) + GAP, ColorMode.RGB)
sheet:clear(BACKDROP)
for index, frame in ipairs(frames) do
  local rendered = Image(sprite.width, sprite.height, ColorMode.RGB)
  rendered:drawSprite(sprite, frame)
  local cell = Image(rendered, crop)
  cell:resize(cellWidth, cellHeight)
  local column, row = (index - 1) % columns, (index - 1) // columns
  sheet:drawImage(cell, Point(GAP + column * (cellWidth + GAP), GAP + row * (cellHeight + GAP)))
end
sheet:saveAs(params["out"])
print(("frames %s, left to right then down, %d columns, scale %d"):format(table.concat(frames, " "), columns, scale))
