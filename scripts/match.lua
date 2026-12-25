local football = dofile("football.lua")
local RIGHT, LEFT = football.RIGHT, football.LEFT
local round, lerp, arc = football.round, football.lerp, football.arc

local WIDTH, HEIGHT = 208, 128
local FRAME_COUNT = 125
local FRAME_DURATION = 0.08

local PASS, PASS_RECEIVED, CROSS, SHOT, GOAL, BALL_LANDED, BALL_STOPPED = 27, 42, 65, 84, 92, 98, 103
local HIT_V, HIT_Z = 78, 17

local field = {
  worldWidth = 500, height = HEIGHT, boardTop = 30, grassTop = 42,
  middleV = 84, farTouchline = 47, nearTouchline = 122, halfwayLine = 170, rightGoalLine = 430,
  penaltyBox = { depth = 80, halfWidth = 31 }, goalBox = { depth = 30, halfWidth = 23 },
  spotDepth = 52, circle = { u = 36, v = 23 }, stripeWidth = 26, tuftCount = 90,
}

---------------------------------------------------------------- players

-- path: { frame, u, v }, script: { first frame, last frame, action, facing }
local players = {
  passer = {
    look = { kit = "red", skin = "light", hair = "brown" }, facing = RIGHT,
    path = { { 0, 70, 92 }, { 27, 138, 85 }, { 38, 154, 84 }, { 110, 318, 116 } },
    script = { { 25, 30, "kick", RIGHT }, { 31, 36, "hop", RIGHT }, { 94, 109, "cheerRun" }, { 110, 124, "cheer", RIGHT } },
  },
  winger = {
    look = { kit = "red", skin = "tan", hair = "blond" }, facing = RIGHT,
    path = { { 0, 92, 60 }, { 42, 206, 62 }, { 65, 264, 58 }, { 72, 270, 58 }, { 104, 332, 97 } },
    script = { { 63, 70, "kick", RIGHT }, { 94, 103, "cheerRun" }, { 104, 124, "cheer", RIGHT } },
  },
  striker = {
    look = { kit = "red", skin = "dark", hair = "black" }, facing = RIGHT,
    path = { { 0, 128, 104 }, { 83, 360, 92 }, { 88, 366, 92 }, { 92, 366, 92 }, { 102, 346, 110 } },
    script = { { 82, 89, "kick", RIGHT }, { 90, 92, "stand", RIGHT }, { 93, 101, "cheerRun" }, { 102, 124, "cheer", LEFT } },
  },
  tackler = {
    look = { kit = "blue", skin = "light", hair = "ginger" }, facing = LEFT,
    path = { { 0, 232, 78 }, { 26, 170, 88 }, { 35, 136, 90 }, { 48, 134, 90 }, { 92, 236, 86 } },
    script = { { 27, 41, "slide", LEFT }, { 42, 47, "getUp", LEFT }, { 93, 124, "sulk", RIGHT } },
  },
  blocker = {
    look = { kit = "blue", skin = "dark", hair = "black" }, facing = LEFT,
    path = { { 0, 345, 66 }, { 36, 322, 66 }, { 62, 290, 61 }, { 74, 288, 62 }, { 104, 356, 78 } },
    script = { { 66, 73, "block", LEFT }, { 105, 124, "sulk", RIGHT } },
  },
  marker = {
    look = { kit = "blue", skin = "tan", hair = "brown" }, facing = RIGHT,
    path = { { 0, 205, 92 }, { 65, 318, 80 }, { 84, 336, 78 }, { 100, 376, 88 } },
    script = { { 101, 124, "sulk", RIGHT } },
  },
  goalkeeper = {
    look = { kit = "keeper", skin = "light", hair = "blond" }, facing = LEFT,
    path = { { 0, 422, 84 }, { 66, 422, 80 }, { 80, 418, 86 }, { 86, 418, 86 }, { 94, 410, 75 } },
    script = { { 60, 86, "stand", LEFT }, { 87, 94, "save", LEFT }, { 95, 124, "lie", LEFT } },
  },
}
local playerNames = { "passer", "winger", "striker", "tackler", "blocker", "marker", "goalkeeper" }

local function positionAt(path, time)
  if time >= path[#path][1] then return path[#path][2], path[#path][3] end
  for index = 1, #path - 1 do
    local from, to = path[index], path[index + 1]
    if time < to[1] then
      local progress = (time - from[1]) / (to[1] - from[1])
      return lerp(from[2], to[2], progress), lerp(from[3], to[3], progress)
    end
  end
end

---------------------------------------------------------------- ball

local touchOffsets = { 0, 2, 3, 3, 2, 1, 0, 0 }

local function dribble(player, time)
  local u, v = positionAt(player.path, time)
  return { u = u + 10 + touchOffsets[time % 8 + 1], v = v + 1, z = 0 }
end

local function travel(from, to, progress, arcHeight)
  return {
    u = lerp(from.u, to.u, progress),
    v = lerp(from.v, to.v, progress),
    z = lerp(from.z, to.z, progress) + arcHeight * arc(progress),
  }
end

local function ballAt(time)
  local shotU, shotV = positionAt(players.striker.path, SHOT)
  local volley = { u = shotU + 9, v = shotV + 1, z = 5 }
  local inNet = { u = field.rightGoalLine + 13, v = HIT_V, z = HIT_Z }
  local landed = { u = field.rightGoalLine + 8, v = HIT_V + 2, z = 0 }
  if time < PASS then return dribble(players.passer, time) end
  if time < PASS_RECEIVED then
    local progress = (time - PASS) / (PASS_RECEIVED - PASS)
    return travel(dribble(players.passer, PASS), dribble(players.winger, PASS_RECEIVED), progress, 3)
  end
  if time < CROSS then return dribble(players.winger, time) end
  if time < SHOT then
    return travel(dribble(players.winger, CROSS), volley, (time - CROSS) / (SHOT - CROSS), 34)
  end
  if time < GOAL then return travel(volley, inNet, (time - SHOT) / (GOAL - SHOT), 2) end
  if time < BALL_LANDED then return travel(inNet, landed, ((time - GOAL) / (BALL_LANDED - GOAL)) ^ 2, 0) end
  if time < BALL_STOPPED then
    return travel(landed, landed, (time - BALL_LANDED) / (BALL_STOPPED - BALL_LANDED), 4)
  end
  return landed
end

---------------------------------------------------------------- scene

local function positionsOf(player)
  local positions = {}
  for time = 0, FRAME_COUNT do
    local u, v = positionAt(player.path, time)
    positions[time] = { u = u, v = v }
  end
  return positions
end

local function strideFor() return 2.6 end
local function actionFor(speed) return speed > 0.3 and "run" or "stand" end

local animations = {}
for index, name in ipairs(playerNames) do
  animations[name] = football.animatePlayer(players[name], positionsOf(players[name]), index * 2, strideFor, actionFor)
end

local function cameraTarget(time)
  local ball = ballAt(time)
  local x = football.worldToScreen(field, ball.u, ball.v)
  return math.max(0, math.min(field.worldWidth - WIDTH - 18, x - 92))
end
local cameras = {}
local camera = cameraTarget(0)
for time = 0, FRAME_COUNT - 1 do
  camera = lerp(camera, cameraTarget(math.min(time + 4, FRAME_COUNT - 1)), 0.18)
  cameras[time] = round(camera)
end

local depthSortedNames = { "goal back", "ball", "goal front", table.unpack(playerNames) }
local layerNames = { "crowd", "pitch", "shadows" }
for _, name in ipairs(depthSortedNames) do layerNames[#layerNames + 1] = name end
for _, name in ipairs({ "effects", "goal text", "scoreboard" }) do layerNames[#layerNames + 1] = name end
local sprite, layers = football.createSprite(WIDTH, HEIGHT, FRAME_COUNT, FRAME_DURATION, layerNames)

local pitch = football.drawPitch(field)
local idleCrowd = { football.drawCrowd(field, 0, false), football.drawCrowd(field, 1, false) }
local cheeringCrowd = { football.drawCrowd(field, 0, true), football.drawCrowd(field, 1, true) }
local goal = football.createGoal(field, field.rightGoalLine, 1, { v = HIT_V, z = HIT_Z })
local bulges = { [92] = 3, [93] = 7, [94] = 8, [95] = 6, [96] = 3, [97] = 1 }
local ballRotation = 0

local function drawShotTrail(image, time, cameraX)
  for age = 1, 4 do
    local trail = ballAt(math.max(SHOT, time - age * 0.7))
    local x, y = football.worldToScreen(field, trail.u, trail.v, trail.z)
    local position = { x = x - cameraX - 3, y = y - football.BALL_RADIUS }
    football.drawCapsule(image, position, position, 2.6 - age * 0.45, football.hex(0xffffff, 170 - age * 35))
  end
end

local function drawFrame(time)
  local frame, cameraX = time + 1, cameras[time]
  local isCheering = time >= GOAL + 1
  local crowd = (isCheering and cheeringCrowd or idleCrowd)[(time // (isCheering and 3 or 7)) % 2 + 1]
  sprite:newCel(layers["crowd"], frame, Image(crowd, Rectangle(cameraX, 0, WIDTH, field.boardTop)), Point(0, 0))
  sprite:newCel(layers["pitch"], frame, Image(pitch, Rectangle(cameraX, 0, WIDTH, HEIGHT)), Point(0, 0))

  local shadows, items = Image(WIDTH, HEIGHT), {}
  for _, name in ipairs(playerNames) do
    football.drawShadow(shadows, field, animations[name][time], cameraX, 7)
    items[name] = football.playerItem(field, animations[name][time])
  end
  local ball, previousBall = ballAt(time), ballAt(math.max(0, time - 1))
  ballRotation = ballRotation + math.deg((ball.u - previousBall.u) / 5)
  football.drawShadow(shadows, field, ball, cameraX, 4)
  items["ball"] = football.ballItem(field, ball, ballRotation)
  items["goal back"], items["goal front"] = goal.itemsFor(bulges[time] or 0)
  sprite:newCel(layers["shadows"], frame, shadows, Point(0, 0))
  football.placeByDepth(sprite, layers, depthSortedNames, frame, cameraX, items)

  local effects = Image(WIDTH, HEIGHT)
  if time > SHOT and time <= GOAL then drawShotTrail(effects, time, cameraX) end
  if time > GOAL + 1 then football.drawConfetti(effects, time - GOAL - 1, 110) end
  sprite:newCel(layers["effects"], frame, effects, Point(0, 0))
  if time > GOAL + 1 then
    sprite:newCel(layers["goal text"], frame, football.drawGoalText(WIDTH, HEIGHT, 35, time - GOAL - 2), Point(0, 0))
  end
  local hasScored = time > GOAL
  local scoreboard = football.drawScoreboard({
    clock = "89:" .. 50 + math.floor(time * FRAME_DURATION),
    homeScore = hasScored and 1 or 0, awayScore = 0,
    secondsSinceGoal = hasScored and (time - GOAL) * FRAME_DURATION or nil,
  })
  sprite:newCel(layers["scoreboard"], frame, scoreboard, Point(4, 3))
end

app.transaction("Draw match", function()
  for time = 0, FRAME_COUNT - 1 do drawFrame(time) end
end)

local scenes = {
  { "dribble", 0, PASS - 1 }, { "pass", PASS, CROSS - 1 }, { "cross", CROSS, SHOT - 1 },
  { "shot", SHOT, GOAL - 1 }, { "goal", GOAL, FRAME_COUNT - 1 },
}
for _, scene in ipairs(scenes) do sprite:newTag(scene[2] + 1, scene[3] + 1).name = scene[1] end

sprite:saveAs(app.params["out"])
