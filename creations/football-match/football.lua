-- Shared by the match scripts, which load it with dofile

-- World axes: u along the pitch, v towards the viewer (screen y of the ground), z upwards
local SKEW = 0.5
local RIGHT, LEFT = 1, -1

local function hex(value, alpha)
  return Color{ r = (value >> 16) & 255, g = (value >> 8) & 255, b = value & 255, a = alpha or 255 }
end

local OUTLINE = hex(0x2b1b2e)
local WHITE = hex(0xffffff)
local YELLOW = hex(0xffd83d)
local SHADOW = hex(0x16402a, 110)
local GRASS, GRASS_LIGHT, GRASS_TUFT = hex(0x5cbf4a), hex(0x70d058), hex(0x46a53f)
local PITCH_LINE = hex(0xe9f7dc)

local skins = {
  light = { hex(0xffcf9f), hex(0xe39a6c) },
  tan = { hex(0xe0a06a), hex(0xb87446) },
  dark = { hex(0x9a5b3c), hex(0x74402f) },
}
local hairs = {
  brown = { hex(0x6b3a26), hex(0x9c5a34) },
  blond = { hex(0xd99a2b), hex(0xffd25e) },
  black = { hex(0x33283c), hex(0x54445f) },
  ginger = { hex(0xb8481f), hex(0xe87a35) },
}
local kits = {
  red = {
    shirt = { hex(0xe8393f), hex(0xb0233f) }, shirtOutline = hex(0x74162f),
    shorts = { WHITE, hex(0xc3cbe0) }, socks = { hex(0x2f4fa8), hex(0x22367a) }, boots = hex(0xffc933),
  },
  blue = {
    shirt = { hex(0x3f86f0), hex(0x2b5fc0) }, shirtOutline = hex(0x1b3478),
    shorts = { hex(0x2c3a80), hex(0x202a60) }, socks = { WHITE, hex(0xc3cbe0) }, boots = hex(0xff8a4a),
  },
  keeper = {
    shirt = { hex(0x9be04a), hex(0x64ad35) }, shirtOutline = hex(0x2f5a26),
    shorts = { hex(0x3a3f52), hex(0x2a2e3e) }, socks = { hex(0x9be04a), hex(0x64ad35) }, boots = WHITE,
  },
  visitorKeeper = {
    shirt = { hex(0xffa53d), hex(0xd9742b) }, shirtOutline = hex(0x7a3518),
    shorts = { hex(0x3a3f52), hex(0x2a2e3e) }, socks = { hex(0xffa53d), hex(0xd9742b) }, boots = WHITE,
  },
}

---------------------------------------------------------------- drawing helpers

local function round(value)
  return math.floor(value + 0.5)
end

local function lerp(from, to, progress)
  return from + (to - from) * progress
end

local function arc(progress)
  return 4 * progress * (1 - progress)
end

local function scatter(a, b)
  return (a * 7919 + b * 104729 + a * b * 31) % 9973
end

local function plot(image, x, y, color)
  if x >= 0 and x < image.width and y >= 0 and y < image.height then image:drawPixel(x, y, color) end
end

local function fillRect(image, left, top, width, height, color)
  for y = top, top + height - 1 do
    for x = left, left + width - 1 do plot(image, x, y, color) end
  end
end

local function drawLine(image, from, to, thickness, color)
  local steps = math.max(1, math.ceil(math.max(math.abs(to.x - from.x), math.abs(to.y - from.y))))
  for step = 0, steps do
    local x, y = round(lerp(from.x, to.x, step / steps)), round(lerp(from.y, to.y, step / steps))
    fillRect(image, x, y, thickness, thickness, color)
  end
end

local function drawCapsule(image, from, to, radius, color)
  local dx, dy = to.x - from.x, to.y - from.y
  local lengthSquared = dx * dx + dy * dy
  for y = math.floor(math.min(from.y, to.y) - radius), math.ceil(math.max(from.y, to.y) + radius) do
    for x = math.floor(math.min(from.x, to.x) - radius), math.ceil(math.max(from.x, to.x) + radius) do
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
    return x >= 0 and x < source.width and y >= 0 and y < source.height
      and app.pixelColor.rgbaA(source:getPixel(x, y)) > 0
  end
  for y = 0, image.height - 1 do
    for x = 0, image.width - 1 do
      if not isFilled(x, y)
        and (isFilled(x - 1, y) or isFilled(x + 1, y) or isFilled(x, y - 1) or isFilled(x, y + 1)) then
        plot(image, x, y, color)
      end
    end
  end
end

local function mirror(image)
  local mirrored = Image(image.width, image.height)
  for y = 0, image.height - 1 do
    for x = 0, image.width - 1 do
      mirrored:drawPixel(image.width - 1 - x, y, image:getPixel(x, y))
    end
  end
  return mirrored
end

---------------------------------------------------------------- text

local smallGlyphs = {
  ["0"] = "111101101101111", ["1"] = "010110010010111", ["2"] = "111001111100111", ["3"] = "111001111001111",
  ["4"] = "101101111001001", ["5"] = "111100111001111", ["6"] = "111100111101111", ["7"] = "111001010010010",
  ["8"] = "111101111101111", ["9"] = "111101111001111", ["-"] = "000000111000000", [":"] = "000010000010000",
  A = "010101111101101", B = "110101110101110", C = "111100100100111", E = "111100110100111", F = "111100110100100",
  I = "111010010010111", L = "100100100100111", O = "111101101101111", P = "111101111100100",
  R = "110101110101101", T = "111010010010010", U = "101101101101111", X = "101101010101101",
  Y = "101101010010010", Z = "111001010100111", ["!"] = "010010010000010",
}
local bigGlyphs = {
  B = "11110110111101111110110111101111110",
  U = "11011110111101111011110111111101110",
  T = "11111111110111001110011100111001110",
  ["!"] = "01110011100111001110000000111001110",
}

local function drawGlyph(image, bits, columns, left, top, scale, color)
  for index = 1, #bits do
    if bits:sub(index, index) == "1" then
      local column, row = (index - 1) % columns, (index - 1) // columns
      fillRect(image, left + column * scale, top + row * scale, scale, scale, color)
    end
  end
end

local function drawSmallText(image, text, left, top, color)
  for index = 1, #text do
    local bits = smallGlyphs[text:sub(index, index)]
    if bits then drawGlyph(image, bits, 3, left + (index - 1) * 4, top, 1, color) end
  end
end

---------------------------------------------------------------- stadium

local function drawPitch(field)
  local image = Image(field.worldWidth, field.height)
  local function goalLineDepth(u)
    local fromRight = field.rightGoalLine - u
    if not field.leftGoalLine then return fromRight end
    return math.min(fromRight, u - field.leftGoalLine)
  end
  local function isOnLine(u, v)
    local depth, fromMiddle = goalLineDepth(u), math.abs(v - field.middleV)
    if v < field.farTouchline or v > field.nearTouchline or depth < -1 then return false end
    if v == field.farTouchline or v == field.nearTouchline then return true end
    local function isBox(box)
      return (fromMiddle <= box.halfWidth and (depth == box.depth or depth == box.depth - 1))
        or (depth <= box.depth and fromMiddle == box.halfWidth)
    end
    local circle = math.sqrt(((u - field.halfwayLine) / field.circle.u) ^ 2 + (fromMiddle / field.circle.v) ^ 2)
    return u == field.halfwayLine or u == field.halfwayLine + 1 or depth == 0 or depth == -1
      or math.abs(circle - 1) < 0.9 / field.circle.u
      or isBox(field.penaltyBox) or isBox(field.goalBox)
      or (math.abs(depth - field.spotDepth) <= 1 and fromMiddle == 0)
  end
  for y = field.grassTop, field.height - 1 do
    for x = 0, field.worldWidth - 1 do
      local u = x - math.floor(SKEW * (y - field.middleV))
      local color = (u // field.stripeWidth) % 2 == 0 and GRASS_LIGHT or GRASS
      if isOnLine(u, y) then color = PITCH_LINE end
      image:drawPixel(x, y, color)
    end
  end
  for index = 1, field.tuftCount do
    local x, y = scatter(index, 3) % field.worldWidth, field.grassTop + 4 + scatter(index, 8) % (field.height - field.grassTop - 6)
    plot(image, x, y, GRASS_TUFT)
    plot(image, x + 1, y + 1, GRASS_TUFT)
    plot(image, x + 2, y, GRASS_TUFT)
  end

  local boards = {
    { "PIXEL PLAY", hex(0x2f4fa8), WHITE }, { "ALLEZ!", hex(0xf4f1e6), hex(0xb0233f) },
    { "FOOT", hex(0xffc933), OUTLINE }, { "PIXEL PLAY", hex(0xb0233f), WHITE },
  }
  local boardWidth = 50
  for index = 0, field.worldWidth // boardWidth do
    local text, background, foreground = table.unpack(boards[index % #boards + 1])
    local left = index * boardWidth
    fillRect(image, left, field.boardTop, boardWidth, field.grassTop - field.boardTop, background)
    fillRect(image, left, field.boardTop, boardWidth, 1, OUTLINE)
    fillRect(image, left, field.grassTop - 1, boardWidth, 1, OUTLINE)
    fillRect(image, left, field.boardTop, 1, field.grassTop - field.boardTop, OUTLINE)
    drawSmallText(image, text, left + (boardWidth - #text * 4) // 2 + 1, field.boardTop + 4, foreground)
  end
  return image
end

local crowdShirts = { hex(0xc9474f), hex(0x5078bd), hex(0xd8d3df), hex(0xd3a548), hex(0x7a5f93), hex(0xc9474f) }
local crowdSkins = { hex(0xe2b48e), hex(0xb98058), hex(0x7d4e3c) }
local crowdHairs = { hex(0x5b3a35), hex(0x2f2638), hex(0xb98a45) }

local function drawCrowd(field, variant, isCheering)
  local image = Image(field.worldWidth, field.boardTop)
  fillRect(image, 0, 0, field.worldWidth, field.boardTop, hex(0x3b3353))
  for row = 0, field.boardTop // 6 - 1 do
    for column = 0, field.worldWidth // 6 do
      local seed = scatter(column + 1, row + 5)
      local isUp
      if isCheering then isUp = (seed + variant) % 2 == 0 else isUp = seed % 8 == variant * 4 end
      local x = column * 6 + (row % 2) * 3
      local y = 3 + row * 6 - (isUp and (isCheering and 2 or 1) or 0)
      local shirt, skin = crowdShirts[seed % #crowdShirts + 1], crowdSkins[seed % #crowdSkins + 1]
      fillRect(image, x, y + 3, 5, 6, shirt)
      fillRect(image, x + 1, y, 3, 3, skin)
      fillRect(image, x + 1, y, 3, 1, crowdHairs[seed % 7 % #crowdHairs + 1])
      if isCheering and isUp then
        fillRect(image, x, y, 1, 3, skin)
        fillRect(image, x + 4, y, 1, 3, skin)
      end
    end
  end
  return image
end

local function worldToScreen(field, u, v, z)
  return u + SKEW * (v - field.middleV), v - (z or 0)
end

---------------------------------------------------------------- goal

local BAR_HEIGHT, NET_HEIGHT, NET_DEPTH = 30, 24, 14
local NET = hex(0xffffff, 135)

-- netSide: 1 when the net is on the right of the goal line, -1 when it is on the left
-- hit: point of the net that the ball stretches
local function createGoal(field, goalLine, netSide, hit)
  local farPost, nearPost = field.middleV - 18, field.middleV + 18
  local originX, originY = goalLine - (netSide == 1 and 30 or 45), farPost - 46

  local function goalPoint(u, v, z)
    local x, y = worldToScreen(field, u, v, z)
    return { x = x - originX, y = y - originY }
  end

  local function drawPosts(hasFarPost)
    local posts = Image(80, 100)
    if hasFarPost then
      drawLine(posts, goalPoint(goalLine, farPost, 0), goalPoint(goalLine, farPost, BAR_HEIGHT), 2, WHITE)
    end
    drawLine(posts, goalPoint(goalLine, farPost, BAR_HEIGHT), goalPoint(goalLine, nearPost, BAR_HEIGHT), 2, WHITE)
    drawLine(posts, goalPoint(goalLine, nearPost, 0), goalPoint(goalLine, nearPost, BAR_HEIGHT), 2, WHITE)
    addOutline(posts, OUTLINE)
    return posts
  end

  -- The posts are outlined as one shape, then split: the crossbar and the near post hide the players
  -- in the goal mouth, and the far post stays behind them
  local allPosts, frontPosts = drawPosts(true), drawPosts(false)
  local function drawSplitPosts(image, isFront)
    for y = 0, allPosts.height - 1 do
      for x = 0, allPosts.width - 1 do
        local isFrontPixel = app.pixelColor.rgbaA(frontPosts:getPixel(x, y)) > 0
        local isDrawn = app.pixelColor.rgbaA(allPosts:getPixel(x, y)) > 0
        if isDrawn and isFrontPixel == isFront then image:drawPixel(x, y, allPosts:getPixel(x, y)) end
      end
    end
  end

  local function drawBack(bulge)
    local net = Image(80, 100)
    local function backPoint(v, z)
      local distanceSquared = (v - hit.v) ^ 2 + (z - hit.z) ^ 2
      return goalPoint(goalLine + netSide * (NET_DEPTH + bulge * math.exp(-distanceSquared / 90)), v, z)
    end
    for v = farPost, nearPost, 4 do
      for z = 0, NET_HEIGHT - 4, 4 do drawLine(net, backPoint(v, z), backPoint(v, z + 4), 1, NET) end
      drawLine(net, goalPoint(goalLine, v, BAR_HEIGHT), backPoint(v, NET_HEIGHT), 1, NET)
    end
    for z = 0, NET_HEIGHT, 4 do
      for v = farPost, nearPost - 4, 4 do drawLine(net, backPoint(v, z), backPoint(v + 4, z), 1, NET) end
      drawLine(net, goalPoint(goalLine, farPost, z), backPoint(farPost, z), 1, NET)
    end
    drawSplitPosts(net, false)
    return net
  end

  local function drawFront()
    local net = Image(80, 100)
    for z = 0, NET_HEIGHT, 4 do
      drawLine(net, goalPoint(goalLine, nearPost, z), goalPoint(goalLine + netSide * NET_DEPTH, nearPost, z), 1, NET)
    end
    for depth = 4, NET_DEPTH, 5 do
      drawLine(net, goalPoint(goalLine + netSide * depth, nearPost, 0), goalPoint(goalLine + netSide * depth, nearPost, NET_HEIGHT), 1, NET)
    end
    drawSplitPosts(net, true)
    return net
  end

  local backs, front = {}, drawFront()
  return {
    itemsFor = function(bulge)
      backs[bulge] = backs[bulge] or drawBack(bulge)
      return { depth = farPost, image = backs[bulge], x = originX, y = originY },
        { depth = nearPost, image = front, x = originX, y = originY }
    end,
  }
end

---------------------------------------------------------------- players

local FIGURE_SIZE = 56
local FIGURE_X, FIGURE_GROUND = 28, 46
local HIP_HEIGHT = 10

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

-- Angles in degrees from straight down, positive towards the facing side
local function extend(from, angle, length)
  local radians = math.rad(angle)
  return { x = from.x + math.sin(radians) * length, y = from.y + math.cos(radians) * length }
end

local function drawFigure(look, pose)
  local kit, skin, hair = kits[look.kit], skins[look.skin], hairs[look.hair]
  local lean = math.rad(pose.lean or 0)
  local spread = pose.spread or 0
  local hip = { x = FIGURE_X, y = FIGURE_GROUND - HIP_HEIGHT + (pose.drop or 0) }
  local figure = Image(FIGURE_SIZE, FIGURE_SIZE)

  local function fromHip(forward, down)
    return {
      x = hip.x + forward * math.cos(lean) - down * math.sin(lean),
      y = hip.y + forward * math.sin(lean) + down * math.cos(lean),
    }
  end

  local function drawPart(paint, outlineColor)
    local part = Image(FIGURE_SIZE, FIGURE_SIZE)
    paint(part)
    addOutline(part, outlineColor)
    figure:drawImage(part, Point(0, 0))
  end

  local function drawLeg(thighAngle, kneeFlex, shade)
    drawPart(function(part)
      local shinAngle = thighAngle - kneeFlex
      local knee = extend(hip, thighAngle, 4.2)
      local ankle = extend(knee, shinAngle, 4.2)
      drawCapsule(part, hip, knee, 1.5, skin[shade])
      drawCapsule(part, extend(knee, shinAngle, 1.5), ankle, 1.3, kit.socks[shade])
      drawCapsule(part, ankle, extend(ankle, shinAngle + 90, 2.4), 1.1, kit.boots)
      drawCapsule(part, hip, extend(hip, thighAngle, 2.5), 2.2, kit.shorts[shade])
    end, OUTLINE)
  end

  local function drawArm(shoulderX, armAngle, elbowFlex, shade)
    drawPart(function(part)
      local angle = armAngle - (pose.lean or 0)
      local shoulder = fromHip(shoulderX, -6)
      local elbow = extend(shoulder, angle, 3.6)
      drawCapsule(part, elbow, extend(elbow, angle + elbowFlex, 3.2), 1.1, skin[shade])
      drawCapsule(part, shoulder, elbow, 1.3, kit.shirt[shade])
    end, kit.shirtOutline)
  end

  drawArm(1 + spread, pose.farArm, pose.farElbow, 2)
  drawLeg(pose.farThigh, pose.farKnee, 2)
  drawLeg(pose.nearThigh, pose.nearKnee, 1)

  drawPart(function(part)
    drawCapsule(part, fromHip(0, -1), fromHip(0, -1), 2.9, kit.shorts[1])
    drawCapsule(part, fromHip(0, -2.5), fromHip(1, -5), 3.2, kit.shirt[1])
    for y = 0, FIGURE_SIZE - 1 do
      for x = 0, FIGURE_SIZE - 1 do
        local forward = (x - hip.x) * math.cos(lean) + (y - hip.y) * math.sin(lean)
        if forward < -1.5 and part:getPixel(x, y) == kit.shirt[1].rgbaPixel then plot(part, x, y, kit.shirt[2]) end
      end
    end
  end, OUTLINE)

  local headColors = { o = OUTLINE, e = OUTLINE, h = hair[1], H = hair[2], s = skin[1], S = skin[2] }
  local headCenter = fromHip(2, -13)
  for row, pixels in ipairs(headRows) do
    for column = 1, #pixels do
      local color = headColors[pixels:sub(column, column)]
      if color then plot(figure, round(headCenter.x) + column - 7, round(headCenter.y) + row - 6, color) end
    end
  end

  drawArm(1 - spread, pose.nearArm, pose.nearElbow, 1)
  return figure
end

local thighAngles = { 38, 24, 2, -20, -36, -14, 22, 44 }
local kneeFlexes = { 10, 32, 18, 8, 28, 88, 96, 50 }
local bodyDrops = { 0, 1, 0, -1, 0, 1, 0, -1 }
local kickThighs = { -30, -34, 25, 62, 72, 45, 20 }
local kickKnees = { 60, 95, 15, 0, 5, 15, 15 }

local function runPose(step)
  local near, far = step % 8 + 1, (step + 4) % 8 + 1
  return {
    nearThigh = thighAngles[near], nearKnee = kneeFlexes[near], farThigh = thighAngles[far], farKnee = kneeFlexes[far],
    nearArm = -thighAngles[near], nearElbow = 80, farArm = -thighAngles[far], farElbow = 80,
    drop = bodyDrops[near], lean = 4,
  }
end

local function sprintPose(step)
  local pose = runPose(step)
  pose.nearThigh, pose.farThigh = pose.nearThigh * 1.3, pose.farThigh * 1.3
  pose.nearArm, pose.farArm = pose.nearArm * 1.4, pose.farArm * 1.4
  pose.lean = 17
  return pose
end

local throwArms = { -120, -160, 170, 110, 60, 30 }

-- Bicycle kick: the near leg strikes above the head on the seventh drawing
local bicycleLeans = { -15, -35, -55, -70, -80, -86, -88, -88, -86, -84, -82 }
local bicycleNearThighs = { -20, 0, 30, 70, 120, 165, 185, 170, 150, 130, 115 }
local bicycleNearKnees = { 70, 80, 80, 60, 30, 5, 0, 5, 15, 20, 30 }
local bicycleFarThighs = { 40, 80, 120, 150, 150, 130, 105, 95, 90, 90, 90 }

local function raiseArms(pose)
  pose.nearArm, pose.nearElbow, pose.farArm, pose.farElbow, pose.spread = -125, -35, 125, 35, 3
  return pose
end

local function standPose(time)
  return {
    nearThigh = 8, nearKnee = 8, farThigh = -8, farKnee = 4, nearArm = -8, nearElbow = 25, farArm = 10, farElbow = 25,
    drop = (time // 5) % 2,
  }
end

-- Each action returns a pose, the height above the ground and a key that identifies the drawing
local actions = {
  run = function(context)
    return runPose(context.step), 0, "run" .. context.step % 8
  end,
  stand = function(context)
    return standPose(context.time), 0, "stand" .. (context.time // 5) % 2
  end,
  kick = function(context)
    local index = math.min(context.elapsed + 1, #kickThighs)
    return {
      nearThigh = kickThighs[index], nearKnee = kickKnees[index], farThigh = -8, farKnee = 10,
      nearArm = -45, nearElbow = 30, farArm = 55, farElbow = 30, lean = -8,
    }, 0, "kick" .. index
  end,
  hop = function(context)
    return runPose(0), round(8 * arc(context.progress)), "run0"
  end,
  slide = function()
    return {
      nearThigh = 82, nearKnee = 0, farThigh = 60, farKnee = 75, nearArm = -60, nearElbow = 10,
      farArm = 40, farElbow = 30, lean = -48, drop = 6,
    }, 0, "slide"
  end,
  getUp = function()
    return {
      nearThigh = 70, nearKnee = 110, farThigh = 10, farKnee = 80, nearArm = 20, nearElbow = 20,
      farArm = 30, farElbow = 20, lean = 22, drop = 3,
    }, 0, "getUp"
  end,
  block = function(context)
    return {
      nearThigh = 20, nearKnee = 60, farThigh = -15, farKnee = 50, nearArm = -60, nearElbow = 30,
      farArm = 60, farElbow = 30, lean = -6,
    }, round(9 * arc(context.progress)), "block"
  end,
  save = function(context)
    return {
      nearThigh = 35, nearKnee = 45, farThigh = 10, farKnee = 25, nearArm = -160, nearElbow = -10,
      farArm = 170, farElbow = 10, lean = -26, spread = 2,
    }, round(12 * arc(context.progress)), "save"
  end,
  lie = function()
    return {
      nearThigh = 85, nearKnee = 10, farThigh = 110, farKnee = 70, nearArm = -140, nearElbow = -10,
      farArm = 150, farElbow = 10, lean = -76, drop = 6,
    }, 0, "lie"
  end,
  cheerRun = function(context)
    return raiseArms(runPose(context.step)), 0, "cheerRun" .. context.step % 8
  end,
  cheer = function(context)
    local height = round(8 * math.abs(math.sin((context.time + context.offset) * math.pi / 7)))
    local pose = raiseArms(standPose(0))
    if height > 2 then pose.nearKnee, pose.farKnee, pose.nearThigh = 55, 40, 25 end
    return pose, height, height > 2 and "cheerUp" or "cheerDown"
  end,
  sprint = function(context)
    return sprintPose(context.step), 0, "sprint" .. context.step % 8
  end,
  hold = function(context)
    local pose = runPose(context.step)
    pose.nearArm, pose.nearElbow, pose.farArm, pose.farElbow = 45, 45, 55, 40
    return pose, 0, "hold" .. context.step % 8
  end,
  throw = function(context)
    local index = math.min(context.elapsed + 1, #throwArms)
    return {
      nearThigh = -22, nearKnee = 15, farThigh = 30, farKnee = 10, nearArm = throwArms[index], nearElbow = 10,
      farArm = 60, farElbow = 20, lean = index < 3 and -12 or 12,
    }, 0, "throw" .. index
  end,
  header = function(context)
    local hasStruck = context.progress > 0.4
    return {
      nearThigh = -15, nearKnee = 60, farThigh = 10, farKnee = 50, nearArm = -70, nearElbow = 40,
      farArm = 70, farElbow = 40, lean = hasStruck and 22 or -14,
    }, round(12 * arc(context.progress)), "header" .. tostring(hasStruck)
  end,
  bicycle = function(context)
    local index = math.min(context.elapsed + 1, #bicycleLeans)
    return {
      nearThigh = bicycleNearThighs[index], nearKnee = bicycleNearKnees[index],
      farThigh = bicycleFarThighs[index], farKnee = 30, nearArm = -50, nearElbow = 10, farArm = 60, farElbow = 10,
      lean = bicycleLeans[index],
    }, round(18 * arc(context.progress)), "bicycle" .. index
  end,
  kneeSlide = function()
    local pose = raiseArms({ nearThigh = 35, nearKnee = 125, farThigh = 18, farKnee = 108 })
    pose.drop, pose.lean = 5, -12
    return pose, 0, "kneeSlide"
  end,
  sulk = function()
    return {
      nearThigh = 5, nearKnee = 5, farThigh = -5, farKnee = 0, nearArm = 12, nearElbow = 5,
      farArm = 18, farElbow = 5, lean = 14, drop = 1,
    }, 0, "sulk"
  end,
}

local figureCache = {}

local function figureFor(player, pose, key, facing)
  local look = player.look
  local cacheKey = table.concat({ look.kit, look.skin, look.hair, key, facing }, "/")
  if not figureCache[cacheKey] then
    local figure = drawFigure(look, pose)
    figureCache[cacheKey] = facing == LEFT and mirror(figure) or figure
  end
  return figureCache[cacheKey]
end

-- positions: { u, v } for each frame, plus one after the last
-- strideFor: distance covered by one step of the run cycle at a given speed
-- actionFor: action played when no cue of the script applies
local function animatePlayer(player, positions, offset, strideFor, actionFor)
  local frames, steps, facing = {}, 0, player.facing
  for time = 0, #positions - 1 do
    local u, v = positions[time].u, positions[time].v
    local nextU, nextV = positions[time + 1].u, positions[time + 1].v
    local speed = math.sqrt((nextU - u) ^ 2 + (nextV - v) ^ 2)
    local context = { time = time, step = math.floor(steps), offset = offset, elapsed = 0, progress = 0 }
    local action = actionFor(speed, time)
    if math.abs(nextU - u) > 0.3 then facing = nextU > u and RIGHT or LEFT end
    for _, cue in ipairs(player.script) do
      if time >= cue[1] and time <= cue[2] then
        action, facing = cue[3], cue[4] or facing
        context.elapsed = time - cue[1]
        context.progress = context.elapsed / (cue[2] - cue[1])
      end
    end
    local pose, height, key = actions[action](context)
    frames[time] = { u = u, v = v, z = height, speed = speed, facing = facing, image = figureFor(player, pose, key, facing) }
    steps = steps + speed / strideFor(speed)
  end
  return frames
end

---------------------------------------------------------------- ball

local BALL_SIZE, BALL_CENTER, BALL_RADIUS = 11, 5, 2.7

local function drawBall(rotation)
  local image = Image(BALL_SIZE, BALL_SIZE)
  local center = { x = BALL_CENTER, y = BALL_CENTER }
  drawCapsule(image, center, center, BALL_RADIUS, WHITE)
  for patch = 0, 2 do
    local position = extend(center, -rotation + patch * 120, 1.9)
    plot(image, round(position.x), round(position.y), hex(0x33304a))
  end
  plot(image, BALL_CENTER + 1, BALL_CENTER + 2, hex(0xc9d0de))
  plot(image, BALL_CENTER + 2, BALL_CENTER + 1, hex(0xc9d0de))
  addOutline(image, OUTLINE)
  return image
end

---------------------------------------------------------------- effects

local confettiColors = { hex(0xe8393f), WHITE, YELLOW, hex(0x3f86f0) }

local function drawConfetti(image, elapsed, count)
  for index = 1, count do
    local y = elapsed * (2 + index % 3 * 0.5) - scatter(index, 4) % 60
    local x = scatter(index, 9) % image.width + 3 * math.sin(elapsed / 4 + index)
    local isFlat = (elapsed // 2 + index) % 2 == 0
    if y >= 0 then
      fillRect(image, round(x), round(y), isFlat and 2 or 1, isFlat and 1 or 2, confettiColors[index % 4 + 1])
    end
  end
end

local goalTextScales = { 1, 3, 5, 5, 4 }

local function drawGoalText(width, height, centerY, elapsed)
  local image = Image(width, height)
  local scale = goalTextScales[math.min(elapsed + 1, #goalTextScales)]
  local letters = { { "B", 0 }, { "U", 6 }, { "T", 12 }, { "!", 19 } }
  local left, top = round((width - 24 * scale) / 2), round(centerY - 3.5 * scale)
  local color = elapsed % 8 < 6 and YELLOW or WHITE
  for index, letter in ipairs(letters) do
    local wave = elapsed < 5 and 0 or round(2 * math.sin(elapsed / 2 - index))
    drawGlyph(image, bigGlyphs[letter[1]], 5, left + letter[2] * scale, top + wave, scale, color)
  end
  addOutline(image, OUTLINE)
  addOutline(image, OUTLINE)
  return image
end

---------------------------------------------------------------- scoreboard

local BAR_BOTTOM = 13
local PANEL_DARK, PANEL_DARK_SHINE = hex(0x1d2350), hex(0x333c7a)
local PANEL_LIGHT, PANEL_LIGHT_SHADE = hex(0xf6f4ee), hex(0xcfd3e2)
local SCORE_ROLL_DURATION, SWEEP_DURATION, HIGHLIGHT_DURATION = 0.35, 0.7, 2.4

local scoreGlyphs = {
  ["0"] = "0110100110011001100110010110", ["1"] = "0010011000100010001000100111",
  ["2"] = "0110100100010010010010001111", ["3"] = "1110000100010110000100011110",
  ["4"] = "0010011010101010111100100010", ["5"] = "1111100011100001000110010110",
  ["6"] = "0110100010001110100110010110", ["7"] = "1111000100010010001001000100",
  ["8"] = "0110100110010110100110010110", ["9"] = "0110100110010111000100010110",
  R = "1110100110011110101010011001", O = "0110100110011001100110010110", U = "1001100110011001100110010110",
  B = "1110100110011110100110011110", L = "1000100010001000100010001111", E = "1111100010001110100010001111",
}

local function drawBoldText(image, text, left, top, color)
  for index = 1, #text do
    local bits = scoreGlyphs[text:sub(index, index)]
    drawGlyph(image, bits, 4, left + (index - 1) * 6, top, 1, color)
    drawGlyph(image, bits, 4, left + (index - 1) * 6 + 1, top, 1, color)
  end
end

local function drawPanel(image, left, width, color, shine, shade)
  fillRect(image, left, 1, width, BAR_BOTTOM, color)
  if shine then fillRect(image, left, 1, width, 1, shine) end
  if shade then fillRect(image, left, BAR_BOTTOM - 1, width, 2, shade) end
end

local function drawTeamPanel(image, left, stripeLeft, textLeft, name, shirt, isHighlighted)
  if isHighlighted then
    drawPanel(image, left, 26, shirt[1], nil, shirt[2])
  else
    drawPanel(image, left, 26, PANEL_LIGHT, WHITE, PANEL_LIGHT_SHADE)
    fillRect(image, stripeLeft, 1, 3, BAR_BOTTOM, shirt[1])
    fillRect(image, stripeLeft, BAR_BOTTOM - 1, 3, 2, shirt[2])
  end
  drawBoldText(image, name, textLeft, 4, isHighlighted and WHITE or PANEL_DARK)
end

local function drawRollingDigit(image, digit, left, progress)
  local window = Image(5, BAR_BOTTOM - 2)
  local shift = round((1 - progress) * window.height)
  drawBoldText(window, tostring(digit), 0, 2 + shift, YELLOW)
  if progress < 1 then drawBoldText(window, tostring(digit - 1), 0, 2 + shift - window.height, WHITE) end
  image:drawImage(window, Point(left, 2))
end

local function drawSweep(image, progress)
  local sweep = Image(image.width, image.height)
  local center = progress * (image.width + 30) - 15
  for y = 1, BAR_BOTTOM do
    for offset = 0, 8 do
      local x = round(center) + offset - y // 2
      local isOnBar = x >= 1 and x < image.width - 1
      if isOnBar then plot(sweep, x, y, hex(0xffffff, offset > 1 and offset < 7 and 170 or 80)) end
    end
  end
  image:drawImage(sweep, Point(0, 0))
end

-- board: clock ("67:24"), homeScore, awayScore,
-- secondsSinceGoal (optional, plays the animation of a goal of the home team)
local function drawScoreboard(board)
  local image = Image(108, 15)
  local sinceGoal = board.secondsSinceGoal

  drawPanel(image, 1, 29, PANEL_DARK, PANEL_DARK_SHINE)
  for index, column in ipairs({ 5, 10, 17, 22 }) do
    local digit = board.clock:gsub(":", ""):sub(index, index)
    drawGlyph(image, scoreGlyphs[digit], 4, column, 4, 1, WHITE)
  end
  plot(image, 15, 6, WHITE)
  plot(image, 15, 9, WHITE)

  local isBlinkedOff = sinceGoal and sinceGoal < 1.2 and math.floor(sinceGoal / 0.2) % 2 == 1
  local isHighlighted = sinceGoal ~= nil and sinceGoal < HIGHLIGHT_DURATION and not isBlinkedOff
  drawTeamPanel(image, 30, 30, 36, "ROU", kits.red.shirt, isHighlighted)
  drawTeamPanel(image, 81, 104, 85, "BLE", kits.blue.shirt, false)

  drawPanel(image, 56, 25, PANEL_DARK, PANEL_DARK_SHINE)
  if sinceGoal and sinceGoal < HIGHLIGHT_DURATION then
    drawRollingDigit(image, board.homeScore, 60, math.min(1, sinceGoal / SCORE_ROLL_DURATION))
  else
    drawBoldText(image, tostring(board.homeScore), 60, 4, WHITE)
  end
  fillRect(image, 67, 7, 3, 1, WHITE)
  drawBoldText(image, tostring(board.awayScore), 72, 4, WHITE)

  if sinceGoal and sinceGoal < SWEEP_DURATION then drawSweep(image, sinceGoal / SWEEP_DURATION) end
  addOutline(image, OUTLINE)
  return image
end

---------------------------------------------------------------- scene

local function drawShadow(image, field, item, cameraX, radius)
  local x, y = worldToScreen(field, item.u, item.v)
  local shrunk = radius * (1 - math.min(item.z, 40) / 90)
  for offsetY = -1, 1 do
    for offsetX = -math.ceil(shrunk), math.ceil(shrunk) do
      if (offsetX / shrunk) ^ 2 + (offsetY / 1.6) ^ 2 <= 1 then
        plot(image, round(x) - cameraX + offsetX, round(y) + offsetY, SHADOW)
      end
    end
  end
end

local function playerItem(field, frame)
  local x, y = worldToScreen(field, frame.u, frame.v, frame.z)
  return { depth = frame.v, image = frame.image, x = round(x) - FIGURE_X, y = round(y) - FIGURE_GROUND }
end

local function ballItem(field, ball, rotation)
  local x, y = worldToScreen(field, ball.u, ball.v, ball.z)
  return {
    depth = ball.v, image = drawBall(rotation),
    x = round(x) - BALL_CENTER, y = round(y - BALL_RADIUS) - BALL_CENTER,
  }
end

local function createSprite(width, height, frameCount, frameDuration, layerNames)
  local sprite = Sprite(width, height)
  for _ = 2, frameCount do sprite:newEmptyFrame() end
  for _, frame in ipairs(sprite.frames) do frame.duration = frameDuration end
  local layers = {}
  for index, name in ipairs(layerNames) do
    layers[name] = index == 1 and sprite.layers[1] or sprite:newLayer()
    layers[name].name = name
  end
  return sprite, layers
end

-- The layers in layerNames are consecutive in the sprite: zIndex reorders them by depth in each frame
local function placeByDepth(sprite, layers, layerNames, frame, cameraX, items)
  local sorted, layerRanks = {}, {}
  for rank, name in ipairs(layerNames) do
    layerRanks[name] = rank
    sorted[rank] = name
  end
  table.sort(sorted, function(a, b)
    if items[a].depth ~= items[b].depth then return items[a].depth < items[b].depth end
    return a < b
  end)
  for rank, name in ipairs(sorted) do
    local item = items[name]
    local x = item.x - cameraX
    if x < sprite.width and x + item.image.width > 0 then
      local cel = sprite:newCel(layers[name], frame, item.image, Point(x, item.y))
      cel.zIndex = rank - layerRanks[name]
    end
  end
end

return {
  RIGHT = RIGHT, LEFT = LEFT, OUTLINE = OUTLINE, WHITE = WHITE, BALL_RADIUS = BALL_RADIUS,
  hex = hex,
  round = round,
  lerp = lerp,
  arc = arc,
  scatter = scatter,
  plot = plot,
  fillRect = fillRect,
  drawCapsule = drawCapsule,
  addOutline = addOutline,
  extend = extend,
  drawSmallText = drawSmallText,
  drawPitch = drawPitch,
  drawCrowd = drawCrowd,
  worldToScreen = worldToScreen,
  createGoal = createGoal,
  runPose = runPose,
  raiseArms = raiseArms,
  standPose = standPose,
  actions = actions,
  animatePlayer = animatePlayer,
  drawConfetti = drawConfetti,
  drawGoalText = drawGoalText,
  drawScoreboard = drawScoreboard,
  drawShadow = drawShadow,
  playerItem = playerItem,
  ballItem = ballItem,
  createSprite = createSprite,
  placeByDepth = placeByDepth,
  kits = kits,
}
