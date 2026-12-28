local football = dofile("football.lua")
local RIGHT, LEFT = football.RIGHT, football.LEFT
local round, lerp, arc = football.round, football.lerp, football.arc

local WIDTH, HEIGHT = 320, 180
local FRAME_COUNT = 200
local FRAME_DURATION = 0.05

local BLUE_SHOT, SAVE, THROW = 10, 17, 27
local THROW_RECEIVED, THROUGH_BALL, WING_RECEIVED = 39, 41, 54
local ONE_TWO, ONE_TWO_FLICK, ONE_TWO_RETURN = 93, 101, 111
local CROSS, HEADER, CROSSBAR, OVERHEAD, GOAL = 120, 134, 140, 152, 159
local BALL_LANDED, BALL_STOPPED = 165, 171

local CROSSBAR_HIT = { u = 955, v = 118, z = 31 }
local GOAL_HIT = { v = 108, z = 15 }
local CELEBRATION = { first = GOAL + 5, cameraU = 856 }

local field = {
  worldWidth = 1064, height = HEIGHT, boardTop = 38, grassTop = 50,
  middleV = 114, farTouchline = 56, nearTouchline = 172, halfwayLine = 510, leftGoalLine = 60, rightGoalLine = 960,
  penaltyBox = { depth = 125, halfWidth = 46 }, goalBox = { depth = 46, halfWidth = 29 },
  spotDepth = 84, circle = { u = 66, v = 38 }, stripeWidth = 45, tuftCount = 260,
}

---------------------------------------------------------------- scripted players

-- path: { frame, u, v }, script: { first frame, last frame, action, facing }
local stars = {
  { name = "red keeper", team = "red", look = { kit = "keeper", skin = "tan", hair = "black" }, facing = RIGHT,
    path = { { 0, 88, 116 }, { 9, 88, 114 }, { 17, 86, 103 }, { 19, 87, 103 }, { 26, 108, 110 }, { 34, 114, 111 }, { 60, 114, 114 } },
    script = { { 10, 17, "save", RIGHT }, { 18, 23, "hold", RIGHT }, { 24, 30, "throw", RIGHT }, { 162, 199, "cheer", RIGHT } } },
  { name = "red playmaker", team = "red", look = { kit = "red", skin = "light", hair = "ginger" }, facing = LEFT,
    path = { { 0, 205, 140 }, { 24, 224, 140 }, { 39, 262, 138 }, { 46, 282, 135 }, { 100, 592, 106 }, { 146, 876, 117 },
      { 153, 884, 118 }, { 167, 884, 119 }, { 180, 822, 146 }, { 190, 796, 153 }, { 199, 790, 155 } },
    script = { { 39, 45, "kick", RIGHT }, { 146, 156, "bicycle", LEFT }, { 157, 163, "lie", LEFT }, { 164, 167, "getUp", LEFT },
      { 180, 199, "kneeSlide", LEFT } } },
  { name = "red winger", team = "red", look = { kit = "red", skin = "dark", hair = "black" }, facing = RIGHT,
    path = { { 0, 236, 160 }, { 22, 264, 162 }, { 54, 428, 160 }, { 74, 532, 160 }, { 84, 590, 146 }, { 93, 642, 142 },
      { 111, 748, 134 }, { 120, 802, 140 }, { 132, 832, 146 }, { 160, 836, 148 }, { 186, 752, 144 } },
    script = { { 62, 69, "hop", RIGHT }, { 91, 97, "kick", RIGHT }, { 118, 124, "kick", RIGHT } } },
  { name = "red striker", team = "red", look = { kit = "red", skin = "tan", hair = "blond" }, facing = RIGHT,
    path = { { 0, 500, 102 }, { 40, 540, 104 }, { 92, 700, 108 }, { 101, 712, 108 }, { 106, 726, 106 }, { 134, 882, 112 },
      { 148, 918, 140 }, { 168, 920, 143 }, { 194, 846, 138 } },
    script = { { 99, 105, "kick", RIGHT }, { 129, 139, "header", RIGHT } } },
  { name = "blue shooter", team = "blue", look = { kit = "blue", skin = "dark", hair = "blond" }, facing = LEFT,
    path = { { 0, 250, 118 }, { 10, 200, 112 }, { 18, 180, 112 }, { 40, 184, 112 }, { 160, 460, 112 } },
    script = { { 8, 14, "kick", LEFT }, { 18, 38, "sulk", LEFT } } },
  { name = "blue tackler", team = "blue", look = { kit = "blue", skin = "light", hair = "ginger" }, facing = LEFT,
    path = { { 0, 590, 146 }, { 36, 566, 158 }, { 57, 522, 163 }, { 72, 456, 165 }, { 84, 454, 165 }, { 140, 660, 140 } },
    script = { { 58, 77, "slide", LEFT }, { 78, 83, "getUp", LEFT } } },
  { name = "blue defender", team = "blue", look = { kit = "blue", skin = "tan", hair = "black" }, facing = LEFT,
    path = { { 0, 690, 132 }, { 56, 640, 138 }, { 78, 588, 161 }, { 90, 588, 162 }, { 134, 782, 156 }, { 158, 872, 160 }, { 170, 884, 168 } },
    script = { { 75, 84, "block", LEFT }, { 85, 89, "getUp", LEFT } } },
  { name = "blue keeper", team = "blue", look = { kit = "visitorKeeper", skin = "light", hair = "brown" }, facing = LEFT,
    path = { { 0, 940, 114 }, { 118, 946, 114 }, { 133, 944, 114 }, { 142, 948, 117 }, { 151, 944, 116 }, { 161, 936, 108 } },
    script = { { 0, 134, "stand", LEFT }, { 135, 142, "block", LEFT }, { 143, 152, "stand", LEFT }, { 153, 161, "save", LEFT },
      { 162, 199, "lie", LEFT } } },
}

---------------------------------------------------------------- other players

-- line: position along the pitch when the ball is on each goal line, afterGoal: position during the celebration
local crewRoles = {
  { team = "red", line = { 95, 560 }, v = 74, afterGoal = { u = 712, v = 96 } },
  { team = "red", line = { 85, 530 }, v = 99, afterGoal = { u = 700, v = 124 } },
  { team = "red", line = { 88, 540 }, v = 131, afterGoal = { u = 718, v = 141 } },
  { team = "red", line = { 98, 580 }, v = 160, afterGoal = { u = 680, v = 168 } },
  { team = "red", line = { 190, 800 }, v = 80, afterGoal = { u = 770, v = 112 } },
  { team = "red", line = { 180, 720 }, v = 116, afterGoal = { u = 738, v = 118 } },
  { team = "red", line = { 380, 880 }, v = 78, afterGoal = { u = 848, v = 112 } },
  { team = "blue", line = { 520, 915 }, v = 88, afterGoal = { u = 912, v = 82 } },
  { team = "blue", line = { 500, 905 }, v = 126, afterGoal = { u = 888, v = 112 } },
  { team = "blue", line = { 280, 850 }, v = 74, afterGoal = { u = 854, v = 78 } },
  { team = "blue", line = { 255, 820 }, v = 102, afterGoal = { u = 800, v = 92 } },
  { team = "blue", line = { 265, 790 }, v = 132, afterGoal = { u = 822, v = 124 } },
  { team = "blue", line = { 285, 760 }, v = 158, afterGoal = { u = 728, v = 169 } },
  { team = "blue", line = { 150, 480 }, v = 90, afterGoal = { u = 480, v = 90 } },
}
local crewLooks = {
  { "light", "brown" }, { "dark", "black" }, { "tan", "black" }, { "light", "blond" },
  { "tan", "brown" }, { "light", "ginger" }, { "dark", "brown" }, { "light", "black" }, { "tan", "blond" },
}
local crew = {}
for index, role in ipairs(crewRoles) do
  local skin, hair = table.unpack(crewLooks[(index - 1) % #crewLooks + 1])
  crew[index] = {
    name = role.team .. " " .. index, team = role.team, role = role, facing = role.team == "red" and RIGHT or LEFT, script = {},
    look = { kit = role.team, skin = skin, hair = hair },
    topSpeed = 4.6 + football.scatter(index, 7) % 10 / 10,
  }
end

---------------------------------------------------------------- movement

-- Monotone cubic interpolation: players accelerate and brake without overshooting a keyframe
local function interpolatePath(path, axis, time)
  if time <= path[1][1] then return path[1][axis] end
  if time >= path[#path][1] then return path[#path][axis] end
  local function slope(index)
    return (path[index + 1][axis] - path[index][axis]) / (path[index + 1][1] - path[index][1])
  end
  local function tangent(index)
    if index == 1 then return slope(1) end
    if index == #path then return 0 end
    local before, after = slope(index - 1), slope(index)
    if before * after <= 0 then return 0 end
    return 2 * before * after / (before + after)
  end
  local index = 1
  while time >= path[index + 1][1] do index = index + 1 end
  local from, to = path[index], path[index + 1]
  local duration = to[1] - from[1]
  local t = (time - from[1]) / duration
  return (2 * t ^ 3 - 3 * t ^ 2 + 1) * from[axis] + (t ^ 3 - 2 * t ^ 2 + t) * duration * tangent(index)
    + (3 * t ^ 2 - 2 * t ^ 3) * to[axis] + (t ^ 3 - t ^ 2) * duration * tangent(index + 1)
end

local positions = {}
for _, star in ipairs(stars) do
  positions[star.name] = {}
  for time = 0, FRAME_COUNT do
    positions[star.name][time] = { u = interpolatePath(star.path, 2, time), v = interpolatePath(star.path, 3, time) }
  end
end

---------------------------------------------------------------- ball

local touchOffsets = { 0, 3, 5, 6, 5, 3, 1, 0 }

local function atFeet(name, time, facing, hopHeight)
  local position = positions[name][time]
  return { u = position.u + facing * (10 + touchOffsets[time % 8 + 1]), v = position.v + 1, z = hopHeight or 0 }
end

local function inHands(time)
  local position = positions["red keeper"][time]
  if time >= THROW - 3 then return { u = position.u - 2 + (time - THROW + 3) * 3, v = position.v + 1, z = 26 } end
  return { u = position.u + 8, v = position.v + 1, z = lerp(20, 11, math.min(1, (time - SAVE) / 4)) }
end

local function withOffset(name, time, du, dv, z)
  local position = positions[name][time]
  return { u = position.u + du, v = position.v + dv, z = z }
end

local function travel(from, to, first, last, time, arcHeight)
  local progress = (time - first) / (last - first)
  return {
    u = lerp(from.u, to.u, progress),
    v = lerp(from.v, to.v, progress),
    z = lerp(from.z, to.z, progress) + arcHeight * arc(progress),
  }
end

local function ballAt(time)
  local flick = withOffset("red striker", ONE_TWO_FLICK, 9, 1, 0)
  local headed = withOffset("red striker", HEADER, 6, 1, 32)
  local overhead = withOffset("red playmaker", OVERHEAD, 0, 1, 35)
  local inNet = { u = field.rightGoalLine + 13, v = GOAL_HIT.v, z = GOAL_HIT.z }
  local landed = { u = field.rightGoalLine + 7, v = GOAL_HIT.v + 2, z = 0 }
  if time < BLUE_SHOT then return atFeet("blue shooter", time, LEFT) end
  if time < SAVE then return travel(atFeet("blue shooter", BLUE_SHOT, LEFT), inHands(SAVE), BLUE_SHOT, SAVE, time, 3) end
  if time < THROW then return inHands(time) end
  if time < THROW_RECEIVED then
    return travel(inHands(THROW), atFeet("red playmaker", THROW_RECEIVED, RIGHT), THROW, THROW_RECEIVED, time, 16)
  end
  if time < THROUGH_BALL then return atFeet("red playmaker", time, RIGHT) end
  if time < WING_RECEIVED then
    return travel(atFeet("red playmaker", THROUGH_BALL, RIGHT), atFeet("red winger", WING_RECEIVED, RIGHT),
      THROUGH_BALL, WING_RECEIVED, time, 9)
  end
  if time < ONE_TWO then
    local isKnockedOverTackle = time >= 61 and time <= 70
    return atFeet("red winger", time, RIGHT, isKnockedOverTackle and 9 * arc((time - 61) / 9) or 0)
  end
  if time < ONE_TWO_FLICK then return travel(atFeet("red winger", ONE_TWO, RIGHT), flick, ONE_TWO, ONE_TWO_FLICK, time, 0) end
  if time < ONE_TWO_RETURN then
    return travel(flick, atFeet("red winger", ONE_TWO_RETURN, RIGHT), ONE_TWO_FLICK, ONE_TWO_RETURN, time, 4)
  end
  if time < CROSS then return atFeet("red winger", time, RIGHT) end
  if time < HEADER then return travel(atFeet("red winger", CROSS, RIGHT), headed, CROSS, HEADER, time, 24) end
  if time < CROSSBAR then return travel(headed, CROSSBAR_HIT, HEADER, CROSSBAR, time, 1) end
  if time < OVERHEAD then return travel(CROSSBAR_HIT, overhead, CROSSBAR, OVERHEAD, time, 18) end
  if time < GOAL then return travel(overhead, inNet, OVERHEAD, GOAL, time, 1) end
  if time < BALL_LANDED then
    local progress = ((time - GOAL) / (BALL_LANDED - GOAL)) ^ 2
    return { u = lerp(inNet.u, landed.u, progress), v = lerp(inNet.v, landed.v, progress), z = lerp(inNet.z, 0, progress) }
  end
  if time < BALL_STOPPED then return travel(landed, landed, BALL_LANDED, BALL_STOPPED, time, 3) end
  return landed
end

local ballPositions = {}
for time = 0, FRAME_COUNT - 1 do ballPositions[time] = ballAt(time) end

---------------------------------------------------------------- crew simulation

local CREW_ACCELERATION = 0.34
local PERSONAL_SPACE = 26

-- Area that the crew leaves free so that the overhead kick stays visible
local OVERHEAD_CLEARING = { first = 118, last = CELEBRATION.first - 1, u = 886, v = 110, radius = 58 }

local function crewTarget(member, time)
  if time >= CELEBRATION.first then
    return member.role.afterGoal
  end
  local ball = ballPositions[math.min(time, FRAME_COUNT - 1)]
  local advance = (ball.u - field.leftGoalLine) / (field.rightGoalLine - field.leftGoalLine)
  return {
    u = lerp(member.role.line[1], member.role.line[2], advance),
    v = member.role.v + 0.15 * (ball.v - member.role.v),
  }
end

local function keepClearOf(center, radius, target, position)
  local du, dv = position.u - center.u, (position.v - center.v) * 1.5
  local distance = math.sqrt(du * du + dv * dv)
  if distance == 0 or distance >= radius then return target end
  local push = (radius - distance) * 1.6 / distance
  return { u = target.u + du * push, v = target.v + dv * push }
end

local function avoidOthers(member, target, position, time)
  for _, star in ipairs(stars) do
    target = keepClearOf(positions[star.name][time], PERSONAL_SPACE, target, position)
  end
  if time >= OVERHEAD_CLEARING.first and time <= OVERHEAD_CLEARING.last then
    target = keepClearOf(OVERHEAD_CLEARING, OVERHEAD_CLEARING.radius, target, position)
  end
  if time >= CELEBRATION.first then
    for _, other in ipairs(crew) do
      if other ~= member then target = keepClearOf(positions[other.name][time - 1], PERSONAL_SPACE, target, position) end
    end
  end
  return target
end

local function moveCrewMember(member, time)
  local position, velocity = positions[member.name][time - 1], member.velocity
  local target = avoidOthers(member, crewTarget(member, time), position, time)
  local wantedU, wantedV = (target.u - position.u) * 0.12, (target.v - position.v) * 0.12
  local wantedSpeed = math.sqrt(wantedU ^ 2 + wantedV ^ 2)
  if wantedSpeed > member.topSpeed then
    wantedU, wantedV = wantedU * member.topSpeed / wantedSpeed, wantedV * member.topSpeed / wantedSpeed
  end
  local changeU, changeV = wantedU - velocity.u, wantedV - velocity.v
  local change = math.sqrt(changeU ^ 2 + changeV ^ 2)
  local limit = change > CREW_ACCELERATION and CREW_ACCELERATION / change or 1
  member.velocity = { u = velocity.u + changeU * limit, v = velocity.v + changeV * limit }
  positions[member.name][time] = {
    u = position.u + member.velocity.u,
    v = math.max(field.farTouchline + 6, math.min(field.nearTouchline - 5, position.v + member.velocity.v)),
  }
end

for _, member in ipairs(crew) do
  member.velocity = { u = 0, v = 0 }
  positions[member.name] = { [0] = crewTarget(member, 0) }
end
for time = 1, FRAME_COUNT do
  for _, member in ipairs(crew) do moveCrewMember(member, time) end
end

---------------------------------------------------------------- animations

local SPRINT_SPEED = 3.8

local function strideFor(speed)
  return 2 + speed * 0.6
end

local function actionForTeam(team)
  return function(speed, time)
    if time > GOAL + 2 and team == "red" then return speed > 0.7 and "cheerRun" or "cheer" end
    if speed > SPRINT_SPEED then return "sprint" end
    if speed > 0.5 then return "run" end
    return time > GOAL + 2 and "sulk" or "stand"
  end
end

local players, playerNames, animations = {}, {}, {}
for _, group in ipairs({ stars, crew }) do
  for _, player in ipairs(group) do
    players[#players + 1] = player
    playerNames[#playerNames + 1] = player.name
    animations[player.name] =
      football.animatePlayer(player, positions[player.name], #players * 3, strideFor, actionForTeam(player.team))
  end
end

---------------------------------------------------------------- camera

local function cameraFocus(time)
  time = math.max(0, math.min(FRAME_COUNT - 1, time))
  if time < GOAL + 7 then return football.worldToScreen(field, ballPositions[time].u, ballPositions[time].v) end
  return CELEBRATION.cameraU
end

local function cameraAt(time)
  local sum, weights = 0, 0
  for offset = -20, 20 do
    local weight = math.exp(-(offset / 8) ^ 2)
    sum, weights = sum + weight * cameraFocus(time + 3 + offset), weights + weight
  end
  return math.max(4, math.min(field.worldWidth - WIDTH - 4, sum / weights - WIDTH / 2))
end

local function shakeAt(time)
  for _, impact in ipairs({ { CROSSBAR, 2 }, { GOAL, 3 } }) do
    local elapsed = time - impact[1]
    if elapsed >= 0 and elapsed < 6 then return (elapsed % 2 == 0 and 1 or -1) * impact[2] * (1 - elapsed / 6) end
  end
  return 0
end

---------------------------------------------------------------- effects

local DUST_LIFETIME = 7
local SPEED_LINE = football.hex(0xffffff, 120)

local function isSprinting(name, time)
  return animations[name][time].speed > SPRINT_SPEED
end

local function drawDust(image, time, cameraX)
  for index, name in ipairs(playerNames) do
    for age = 0, DUST_LIFETIME - 1 do
      local origin = time - age
      if origin > 0 and (origin + index) % 3 == 0 then
        local player = animations[name][origin]
        local isAccelerating = player.speed - animations[name][origin - 1].speed > 0.2
        if player.z == 0 and (isSprinting(name, origin) or isAccelerating) then
          local x, y = football.worldToScreen(field, player.u, player.v)
          local position = { x = x - cameraX - player.facing * (5 + age * 0.4), y = y - age * 0.6 }
          local radius = age < 3 and 0.8 + age * 0.4 or 2 - age * 0.2
          football.drawCapsule(image, position, position, radius, football.hex(0xe6f2bf, 190 - age * 24))
        end
      end
    end
  end
end

local function drawSpeedLines(image, time, cameraX)
  for index, name in ipairs(playerNames) do
    local player = animations[name][time]
    if player.speed > 5 and player.z == 0 then
      local x, y = football.worldToScreen(field, player.u, player.v)
      for line, height in ipairs({ 5, 12, 20 }) do
        local flicker = football.scatter(time // 2 + index, line) % 7
        local start = round(x) - cameraX - player.facing * (11 + flicker)
        for distance = 0, 6 + flicker do
          football.plot(image, start - player.facing * distance, round(y) - height, SPEED_LINE)
        end
      end
    end
  end
end

local function drawBallTrail(image, time, cameraX)
  for age = 1, 5 do
    local trail, following = ballPositions[time - age], ballPositions[time - age + 1]
    if trail and math.abs(following.u - trail.u) > 8 then
      local x, y = football.worldToScreen(field, trail.u, trail.v, trail.z)
      local nextX, nextY = football.worldToScreen(field, following.u, following.v, following.z)
      football.drawCapsule(image, { x = x - cameraX, y = y - football.BALL_RADIUS },
        { x = nextX - cameraX, y = nextY - football.BALL_RADIUS }, 2.4 - age * 0.35, football.hex(0xffffff, 150 - age * 26))
    end
  end
end

local function drawCrossbarText(image, cameraX)
  local x, y = football.worldToScreen(field, CROSSBAR_HIT.u, CROSSBAR_HIT.v, CROSSBAR_HIT.z)
  local text = Image(24, 10)
  football.drawSmallText(text, "TOC!", 4, 2, football.WHITE)
  football.addOutline(text, football.OUTLINE)
  local enlarged = Image(48, 20)
  for row = 0, enlarged.height - 1 do
    for column = 0, enlarged.width - 1 do
      enlarged:drawPixel(column, row, text:getPixel(column // 2, row // 2))
    end
  end
  image:drawImage(enlarged, Point(round(x) - cameraX - 44, round(y) - 36))
end

---------------------------------------------------------------- scene

local goalNames = { "left goal back", "left goal front", "right goal back", "right goal front" }
local depthSortedNames = { "ball" }
for _, names in ipairs({ goalNames, playerNames }) do
  for _, name in ipairs(names) do depthSortedNames[#depthSortedNames + 1] = name end
end
local layerNames = { "crowd", "pitch", "shadows", "speed" }
for _, name in ipairs(depthSortedNames) do layerNames[#layerNames + 1] = name end
for _, name in ipairs({ "effects", "goal text", "scoreboard" }) do layerNames[#layerNames + 1] = name end
local sprite, layers = football.createSprite(WIDTH, HEIGHT, FRAME_COUNT, FRAME_DURATION, layerNames)

local pitch = football.drawPitch(field)
local idleCrowd = { football.drawCrowd(field, 0, false), football.drawCrowd(field, 1, false) }
local cheeringCrowd = { football.drawCrowd(field, 0, true), football.drawCrowd(field, 1, true) }
local leftGoal = football.createGoal(field, field.leftGoalLine, -1, GOAL_HIT)
local rightGoal = football.createGoal(field, field.rightGoalLine, 1, GOAL_HIT)
local bulges = { 3, 6, 8, 9, 8, 6, 4, 3, 2, 1 }
local ballRotation = 0

local function drawFrame(time)
  local frame, cameraX = time + 1, round(cameraAt(time) + shakeAt(time))
  local isCheering = time > GOAL
  local crowd = (isCheering and cheeringCrowd or idleCrowd)[(time // (isCheering and 5 or 11)) % 2 + 1]
  sprite:newCel(layers["crowd"], frame, Image(crowd, Rectangle(cameraX, 0, WIDTH, field.boardTop)), Point(0, 0))
  sprite:newCel(layers["pitch"], frame, Image(pitch, Rectangle(cameraX, 0, WIDTH, HEIGHT)), Point(0, 0))

  local shadows, items = Image(WIDTH, HEIGHT), {}
  for _, name in ipairs(playerNames) do
    football.drawShadow(shadows, field, animations[name][time], cameraX, 7)
    items[name] = football.playerItem(field, animations[name][time])
  end
  local ball, previousBall = ballPositions[time], ballPositions[math.max(0, time - 1)]
  ballRotation = ballRotation + math.deg((ball.u - previousBall.u) / 9)
  football.drawShadow(shadows, field, ball, cameraX, 4)
  items["ball"] = football.ballItem(field, ball, ballRotation)
  items["left goal back"], items["left goal front"] = leftGoal.itemsFor(0)
  items["right goal back"], items["right goal front"] = rightGoal.itemsFor(bulges[time - GOAL + 1] or 0)
  sprite:newCel(layers["shadows"], frame, shadows, Point(0, 0))
  football.placeByDepth(sprite, layers, depthSortedNames, frame, cameraX, items)

  local speedEffects = Image(WIDTH, HEIGHT)
  drawDust(speedEffects, time, cameraX)
  drawSpeedLines(speedEffects, time, cameraX)
  sprite:newCel(layers["speed"], frame, speedEffects, Point(0, 0))

  local effects = Image(WIDTH, HEIGHT)
  drawBallTrail(effects, time, cameraX)
  if time >= CROSSBAR and time < CROSSBAR + 9 then drawCrossbarText(effects, cameraX) end
  if time > GOAL + 1 then football.drawConfetti(effects, (time - GOAL - 1) * 0.8, 220) end
  sprite:newCel(layers["effects"], frame, effects, Point(0, 0))
  if time > GOAL + 1 then
    sprite:newCel(layers["goal text"], frame, football.drawGoalText(WIDTH, HEIGHT, 46, time - GOAL - 2), Point(0, 0))
  end

  local hasScored = time > GOAL
  local scoreboard = football.drawScoreboard({
    clock = "67:" .. 24 + math.floor(time * FRAME_DURATION),
    homeScore = hasScored and 3 or 2, awayScore = 2,
    secondsSinceGoal = hasScored and (time - GOAL) * FRAME_DURATION or nil,
  })
  sprite:newCel(layers["scoreboard"], frame, scoreboard, Point(4, 3))
end

app.transaction("Draw counter-attack", function()
  for time = 0, FRAME_COUNT - 1 do drawFrame(time) end
end)

local scenes = {
  { "save", 0, THROW - 1 }, { "break", THROW, WING_RECEIVED - 1 }, { "sprint", WING_RECEIVED, ONE_TWO - 1 },
  { "one-two", ONE_TWO, CROSS - 1 }, { "cross", CROSS, HEADER - 1 }, { "crossbar", HEADER, OVERHEAD - 7 },
  { "bicycle kick", OVERHEAD - 6, GOAL - 1 }, { "goal", GOAL, FRAME_COUNT - 1 },
}
for _, scene in ipairs(scenes) do sprite:newTag(scene[2] + 1, scene[3] + 1).name = scene[1] end

sprite:saveAs(app.params["out"])
