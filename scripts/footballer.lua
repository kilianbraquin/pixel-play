local WIDTH, HEIGHT = 48, 40
local FRAME_COUNT = 8
local FRAME_DURATION = 0.08
local GROUND_Y = 35
local HIP_X, HIP_Y = 20, 25
local THIGH_LENGTH, SHIN_LENGTH = 4.2, 4.2
local UPPER_ARM_LENGTH, FOREARM_LENGTH = 3.6, 3.2
local ELBOW_FLEX = 80
local STRIPE_WIDTH = 16
local SCROLL_PER_FRAME = 2 * STRIPE_WIDTH / FRAME_COUNT
local BALL_RADIUS = 3.3

local function hex(value, alpha)
  return Color{ r = (value >> 16) & 255, g = (value >> 8) & 255, b = value & 255, a = alpha or 255 }
end

local colors = {
  outline = hex(0x2b1b2e),
  hair = hex(0x6b3a26),
  hairLight = hex(0x9c5a34),
  skin = hex(0xffcf9f),
  skinDark = hex(0xe39a6c),
  shirt = hex(0xe8393f),
  shirtDark = hex(0xb0233f),
  shirtOutline = hex(0x74162f),
  shorts = hex(0xffffff),
  shortsDark = hex(0xc3cbe0),
  socks = hex(0x2f4fa8),
  socksDark = hex(0x22367a),
  boot = hex(0xffc933),
  ball = hex(0xffffff),
  ballDark = hex(0xc9d0de),
  ballPatch = hex(0x33304a),
  grass = hex(0x5cbf4a),
  grassLight = hex(0x70d058),
  grassTuft = hex(0x46a53f),
  shadow = hex(0x16402a, 110),
}

local nearLimbs = { skin = colors.skin, shirt = colors.shirt, shorts = colors.shorts, socks = colors.socks }
local farLimbs = { skin = colors.skinDark, shirt = colors.shirtDark, shorts = colors.shortsDark, socks = colors.socksDark }

-- Degrees from vertical, positive forward: contact, down, stance, push, toe-off, swing, passing, reach
local thighAngles = { 38, 24, 2, -20, -36, -14, 22, 44 }
local kneeFlexes = { 10, 32, 18, 8, 28, 88, 96, 50 }
local bodyOffsets = { 0, 1, 0, -1, 0, 1, 0, -1 }
local ballOffsets = { 2, 4, 5, 5, 4, 3, 1, 0 }

local headRows = {
  "...ooooooo...",
  "..ohhHHHhho..",
  ".ohhHHHhhhho.",
  ".ohhhhhhhhho.",
  "ohhhhhhhshho.",
  "ohhhhsshssso.",
  "ohhshsesseso.",
  "ohsSssesseso.",
  ".oosssssssso.",
  "..oSsssssSo..",
  "...ooooooo...",
}
local headColors = {
  o = colors.outline, h = colors.hair, H = colors.hairLight,
  s = colors.skin, S = colors.skinDark, e = colors.outline,
}

local function newCanvas()
  return Image(WIDTH, HEIGHT)
end

local function isOnCanvas(x, y)
  return x >= 0 and x < WIDTH and y >= 0 and y < HEIGHT
end

local function plot(image, x, y, color)
  if isOnCanvas(x, y) then image:drawPixel(x, y, color) end
end

local function drawCapsule(image, from, to, radius, color)
  local dx, dy = to.x - from.x, to.y - from.y
  local lengthSquared = dx * dx + dy * dy
  for y = 0, HEIGHT - 1 do
    for x = 0, WIDTH - 1 do
      local t = lengthSquared == 0 and 0 or ((x - from.x) * dx + (y - from.y) * dy) / lengthSquared
      t = math.max(0, math.min(1, t))
      local offsetX, offsetY = x - from.x - t * dx, y - from.y - t * dy
      if offsetX * offsetX + offsetY * offsetY <= radius * radius then plot(image, x, y, color) end
    end
  end
end

local function addOutline(image, color)
  local source = image:clone()
  local function isFilled(x, y)
    return isOnCanvas(x, y) and app.pixelColor.rgbaA(source:getPixel(x, y)) > 0
  end
  for y = 0, HEIGHT - 1 do
    for x = 0, WIDTH - 1 do
      if not isFilled(x, y)
        and (isFilled(x - 1, y) or isFilled(x + 1, y) or isFilled(x, y - 1) or isFilled(x, y + 1)) then
        plot(image, x, y, color)
      end
    end
  end
end

local function extend(from, angle, length)
  local radians = math.rad(angle)
  return { x = from.x + math.sin(radians) * length, y = from.y + math.cos(radians) * length }
end

local function drawLeg(phase, bodyY, palette)
  local image = newCanvas()
  local hip = { x = HIP_X, y = HIP_Y + bodyY }
  local shinAngle = thighAngles[phase] - kneeFlexes[phase]
  local knee = extend(hip, thighAngles[phase], THIGH_LENGTH)
  local ankle = extend(knee, shinAngle, SHIN_LENGTH)
  local shortsHem = extend(hip, thighAngles[phase], THIGH_LENGTH * 0.6)
  local sockTop = extend(knee, shinAngle, SHIN_LENGTH * 0.35)
  local toe = extend(ankle, shinAngle + 90, 2.4)
  drawCapsule(image, hip, knee, 1.5, palette.skin)
  drawCapsule(image, sockTop, ankle, 1.3, palette.socks)
  drawCapsule(image, ankle, toe, 1.1, colors.boot)
  drawCapsule(image, hip, shortsHem, 2.2, palette.shorts)
  addOutline(image, colors.outline)
  return image
end

local function drawArm(phase, bodyY, palette)
  local image = newCanvas()
  local shoulder = { x = HIP_X + 1, y = HIP_Y - 6 + bodyY }
  local armAngle = -thighAngles[phase]
  local elbow = extend(shoulder, armAngle, UPPER_ARM_LENGTH)
  local hand = extend(elbow, armAngle + ELBOW_FLEX, FOREARM_LENGTH)
  drawCapsule(image, elbow, hand, 1.1, palette.skin)
  drawCapsule(image, shoulder, elbow, 1.3, palette.shirt)
  addOutline(image, colors.shirtOutline)
  return image
end

local function drawTorso(bodyY)
  local image = newCanvas()
  local waist = { x = HIP_X, y = HIP_Y - 1 + bodyY }
  local chest = { x = HIP_X + 1, y = HIP_Y - 5 + bodyY }
  drawCapsule(image, waist, waist, 2.9, colors.shorts)
  drawCapsule(image, { x = waist.x, y = waist.y - 1.5 }, chest, 3.2, colors.shirt)
  for y = 0, HEIGHT - 1 do
    for x = 0, HIP_X - 2 do
      if image:getPixel(x, y) == colors.shirt.rgbaPixel then plot(image, x, y, colors.shirtDark) end
    end
  end
  addOutline(image, colors.outline)
  return image
end

local function drawHead(bodyY)
  local image = newCanvas()
  local left, top = HIP_X - 4, HIP_Y - 18 + bodyY
  for row, pixels in ipairs(headRows) do
    for column = 1, #pixels do
      local color = headColors[pixels:sub(column, column)]
      if color then plot(image, left + column - 1, top + row - 1, color) end
    end
  end
  return image
end

local function ballCenter(frame)
  return { x = 33 + ballOffsets[frame], y = GROUND_Y - BALL_RADIUS }
end

local function drawBall(frame)
  local image = newCanvas()
  local center = ballCenter(frame)
  drawCapsule(image, center, center, BALL_RADIUS, colors.ball)
  for y = 0, HEIGHT - 1 do
    for x = 0, WIDTH - 1 do
      local isFilled = app.pixelColor.rgbaA(image:getPixel(x, y)) > 0
      if isFilled and (x - center.x) + (y - center.y) > 2.4 then plot(image, x, y, colors.ballDark) end
    end
  end
  local rotation = (frame - 1) * 360 / FRAME_COUNT
  for patch = 0, 2 do
    local position = extend(center, -rotation + patch * 120, 2.3)
    drawCapsule(image, position, position, 0.8, colors.ballPatch)
  end
  addOutline(image, colors.outline)
  return image
end

local function drawShadow(frame)
  local image = newCanvas()
  local function drawEllipse(centerX, radiusX)
    for y = GROUND_Y - 1, GROUND_Y + 1 do
      for x = 0, WIDTH - 1 do
        if ((x - centerX) / radiusX) ^ 2 + ((y - GROUND_Y) / 1.6) ^ 2 <= 1 then plot(image, x, y, colors.shadow) end
      end
    end
  end
  drawEllipse(HIP_X, 8)
  drawEllipse(ballCenter(frame).x, 4.5)
  return image
end

local tufts = { { 4, 6 }, { 21, 13 }, { 11, 25 }, { 27, 33 }, { 2, 37 }, { 18, 38 } }

local function drawPitch(frame)
  local image = newCanvas()
  local period = 2 * STRIPE_WIDTH
  local scroll = (frame - 1) * SCROLL_PER_FRAME
  for y = 0, HEIGHT - 1 do
    for x = 0, WIDTH - 1 do
      local isLight = (x + scroll) % period < STRIPE_WIDTH
      plot(image, x, y, isLight and colors.grassLight or colors.grass)
    end
  end
  for _, tuft in ipairs(tufts) do
    for x = 0, WIDTH - 1 do
      local column = (x + scroll) % period
      if column == tuft[1] or column == tuft[1] + 2 then plot(image, x, tuft[2], colors.grassTuft) end
      if column == tuft[1] + 1 then plot(image, x, tuft[2] + 1, colors.grassTuft) end
    end
  end
  return image
end

local function oppositePhase(phase)
  return (phase + FRAME_COUNT / 2 - 1) % FRAME_COUNT + 1
end

local parts = {
  { "pitch", drawPitch },
  { "shadow", drawShadow },
  { "far arm", function(frame) return drawArm(oppositePhase(frame), bodyOffsets[frame], farLimbs) end },
  { "far leg", function(frame) return drawLeg(oppositePhase(frame), bodyOffsets[frame], farLimbs) end },
  { "ball", drawBall },
  { "near leg", function(frame) return drawLeg(frame, bodyOffsets[frame], nearLimbs) end },
  { "torso", function(frame) return drawTorso(bodyOffsets[frame]) end },
  { "head", function(frame) return drawHead(bodyOffsets[frame]) end },
  { "near arm", function(frame) return drawArm(frame, bodyOffsets[frame], nearLimbs) end },
}

local sprite = Sprite(WIDTH, HEIGHT)
for _ = 2, FRAME_COUNT do sprite:newEmptyFrame() end
for _, frame in ipairs(sprite.frames) do frame.duration = FRAME_DURATION end

for index, part in ipairs(parts) do
  local layer = index == 1 and sprite.layers[1] or sprite:newLayer()
  layer.name = part[1]
  for frame = 1, FRAME_COUNT do
    sprite:newCel(layer, frame, part[2](frame), Point(0, 0))
  end
end

sprite:newTag(1, FRAME_COUNT).name = "run"
sprite:saveAs(app.params["out"])
