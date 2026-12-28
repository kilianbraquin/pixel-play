# Animation

`$ASE` and `$SKILL` are defined in [SKILL.md](SKILL.md).

## Build

```lua
local sprite = Sprite(WIDTH, HEIGHT)
for _ = 2, FRAME_COUNT do sprite:newEmptyFrame() end
for _, frame in ipairs(sprite.frames) do frame.duration = 0.08 end -- seconds

for frame = 1, FRAME_COUNT do
  sprite:newCel(layer, frame, drawBody(frame), Point(0, 0))
end

local tag = sprite:newTag(1, FRAME_COUNT)
tag.name = "run"
tag.aniDir = AniDir.PING_PONG -- only for a back and forth, the default is AniDir.FORWARD
```

- Compute each pose from the frame number, so that a change of timing or of drawing applies to the whole animation.
- For a loop, the last frame leads to the first one without repeating it.
- Put each moving part on its own layer, and one tag on each action.
- Give a pause or an impact a longer duration instead of repeated frames.

## Check

Preview the whole animation, then the frames where something happens (contact, impact, change of direction) with `frames=` and `crop=`. In each of them, look for parts that hide each other, jump or disconnect. Still images do not show the fluidity: tell the user that it was not checked.

## Export

```bash
"$ASE" -b <sprite> --scale 4 --save-as <name>.gif
"$ASE" -b --tag run <sprite> --scale 4 --save-as run.gif
"$ASE" -b --split-tags <sprite> --scale 4 --save-as "<name>-{tag}.gif"
"$ASE" -b --frame-range 0,30 <sprite> --save-as "<dir>/{frame000}.png"
```

- With `--frame-range`, `{frame000}` restarts at 0 whatever the first exported frame is.
- GIF has no partial transparency: a translucent pixel on a transparent background becomes opaque. Export to `.webp` to keep it, or put a background behind it.
- GIF durations are multiples of 10 ms.
- `inspect.lua` also reads a GIF, to check its frame count and durations.
