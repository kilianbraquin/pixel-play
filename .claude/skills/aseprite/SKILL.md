---
name: aseprite
description: Create, edit, inspect or export Aseprite sprites and animations (.aseprite, .ase, sprite sheets, pixel art).
---

# Aseprite

Executable: `/Applications/Aseprite.app/Contents/MacOS/aseprite`. Call it by this path: through a symlink it crashes with `gui.xml was not found`.

Always pass `-b` (batch mode, no window). Option order matters: parameters go before the script, and `--scale` goes before `--save-as`.

## Workflow

1. Write a Lua script in `scripts/<name>.lua` that builds the sprite and saves it to `app.params["out"]`.
2. Run it with an absolute output path:
   ```bash
   /Applications/Aseprite.app/Contents/MacOS/aseprite -b --script-param out="$PWD/sprites/<name>.aseprite" --script scripts/<name>.lua
   ```
3. Export an enlarged preview to a temporary directory, then read the PNG to check the drawing:
   ```bash
   /Applications/Aseprite.app/Contents/MacOS/aseprite -b sprites/<name>.aseprite --scale 12 --save-as <tmp>/<name>.png
   ```
4. Fix the script and repeat until the preview looks right.

To edit a sprite that the user may have retouched by hand, open it with `app.open(path)` and change only what is asked. Do not run its creation script again: it would overwrite the retouches.

## Drawing

- Limit the palette, with 3 to 5 shades per material, and shift the hue between shades instead of only changing the brightness.
- Choose one light source and keep it for the whole sprite.
- Put separate parts (outline, fill, highlights) on named layers so that they stay easy to retouch.

## Reference

- Lua API: https://github.com/aseprite/api
- Command line: https://github.com/aseprite/docs/blob/main/cli.md
