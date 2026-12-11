# Character Quality 8.0 — Blender candidates

These are original, non-production candidates. They are intentionally separate
from the live `hero.glb` and `dragon.glb` used by the game.

## Candidate checks

| Model | GLB size | Triangles | UV/skinned surfaces | Bones | Animation clips |
|---|---:|---:|---:|---:|---:|
| Kira | 1,038,400 bytes | 16,712 | 11 | 21 | 9 |
| Pixel | 793,752 bytes | 12,600 | 9 | 17 | 10 |

Godot 4.7.2 imported both GLBs. The headless quality check validates UV arrays,
skinned surfaces, skeletons, triangle budgets, clip names, and actual skeleton
pose changes in representative motion/emotion clips.

## Character Showcase

Open `res://scenes/showcase/character_showcase.tscn` in Godot. Keys: `H`/`P`
select Kira/Pixel, `1`–`9` select clips, `0` selects Pixel's tenth clip, `L`
switches lighting, left-button drag orbits, and the wheel zooms.

The eight candidate views are captured from the running Godot renderer:

| Character | Front | Side | Back | Perspective |
|---|---|---|---|---|
| Kira | ![Kira front](kira-front.png) | ![Kira side](kira-side.png) | ![Kira back](kira-back.png) | ![Kira perspective](kira-perspective.png) |
| Pixel | ![Pixel front](pixel-front.png) | ![Pixel side](pixel-side.png) | ![Pixel back](pixel-back.png) | ![Pixel perspective](pixel-perspective.png) |

`showcase-desktop.png` compares the temporary legacy and candidate Kira models;
`showcase-pixel.png` is an earlier comparison capture. `animations.avi` is a
12-second Godot Movie Maker capture at 1280×720 and 30 FPS, cycling through Kira
Walk/Run/Cast and Pixel Fly/Joy/Support.

Movie Maker reported 0.76 ms average CPU render time and 2.05 ms GPU render time
per frame for this isolated native showcase. These figures are not a browser or
whole-game FPS benchmark. Web export templates were not available during this
stage, so the showcase was not measured in Edge.

## Rebuild

Run Blender 5.3 with:

```powershell
& 'C:\Program Files\Blender Foundation\Blender 5.3\blender.exe' --background --python scripts/blender/build_character_quality_8.py
```

The source `.blend` files are in the ignored `assets/source/character-quality-8`
directory. GLBs are in `godot/assets/models/character_candidates/` and are not
referenced by the game world. Run Godot's editor import followed by:

```powershell
& 'D:\Tools\Godot\Godot_v4.7.2-stable_win64_console.exe' --headless --path .\godot --script res://tests/character_quality_test.gd
```

These are stylized prototypes, not final approved art. Inspect deformations and
materials in the Showcase before considering a future replacement. No lesson or
progress code was changed by the character candidate work.
