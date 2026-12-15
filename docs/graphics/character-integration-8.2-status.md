# Character Integration 8.2 — Status

Branch: `feat/godot-migration`
Date: 2026-12-15
Scope: Beta/Classic character integration, Godot↔Vue readiness, Pixel emotions,
performance measurement, Web export size, visual diagnostics and regression.
Cost: 0 ₽ (no paid generation or cloud services were used).

## 1. Root cause of the lost `godot_ready`

The 8.1 smoke test installed its message listener with `Runtime.evaluate` immediately
after `Page.navigate`. That evaluation can land in the outgoing document, so the listener
disappeared when navigation committed and every bridge message was missed. Two fixes:

- **Harness:** the observer is installed with `Page.addScriptToEvaluateOnNewDocument`, so
  it re-runs in every new document and iframe.
- **App-side handshake (defence in depth):**
  - `godot/scripts/integration/godot_vue_bridge.gd` posts `godot_ready` immediately and
    then every 0.5 s through a `BridgeReadyRetry` timer until `progress_sync` arrives;
    it also answers a new `bridge_hello` message with `godot_ready`.
  - `src/App.vue` sends `bridge_hello` every 0.5 s (max 40 tries) whenever the Godot frame
    loads, on toggle and on iframe reload, and stops as soon as `godot_ready` is received.

Verified in Edge: cold start, full page reload and a second iframe launch without a page
reload all receive `godot_ready` exactly once and `progress_sync`; the retry loop stops
after the handshake (no message storm, no duplicate listeners).

## 2. Character model lifecycle fix

`VisualRoot` originally contained the model directly, and `MotionPose` was appended after
it, so `_using_beta_character()` (which inspected `VisualRoot.get_child(0)`) always
returned `false`. Switching to Beta removed the model but left the old `motion_pose`
reference behind, which broke jump/land tweening afterwards.

Now (`godot/scripts/characters/player_controller.gd`):

- `VisualRoot` has exactly one permanent child, `MotionPose`; character models are swapped
  inside `MotionPose`, so the pose wrapper never becomes stale.
- `_using_beta_character()` and `_current_character_model()` inspect `MotionPose` instead.
- Switching removes the previous model before adding the replacement and reconnects the
  animation player, so repeated switching cannot accumulate models or handlers.
- Beta/Classic is persisted in `localStorage` (`code-mystery-character-style-v1`) for Web
  builds in addition to `user://character_settings.cfg`, so the choice survives a reload
  of the Vue page (Web `user://` is per-origin but was not reliable across reloads).

Pixel uses the same persistence path.

## 3. Pixel emotions

`pixel_follower.gd` maps eight Vue states onto the Beta clips:
`idle/fly → Fly`, `explain/speaking → Talk`, `thinking → Think`,
`hint/error → Support`, `success/celebrate → Joy`. Unknown states fall back to `Fly`.
The final state always wins under rapid transitions, and closing a lesson emits `idle`
plus `LessonMovie.vue`'s existing `onUnmounted(pause)` → `stopVoice()`, which pauses audio,
cancels `speechSynthesis` and resets Pixel to idle.

Headless coverage (`godot/tests/character_style_test.gd`) now asserts:
eight accepted states, rapid transition settling, no duplicated `VisualRoot` children,
exactly one `animation_finished` connection after repeated switching, valid `MotionPose`,
preserved player position, Walk/Run availability, interaction clip start, and Pixel
model/animator replacement.

`godot/tests/world_quality_test.gd` now checks **all eight** artifacts (portal, library,
robot, forest, loops, while, alchemy, arrays) instead of the previous seven.

## 4. Browser verification (Edge, hardware ANGLE)

`scripts/godot/character-integration-8.2-browser-test.ps1`, dedicated temporary Edge
profile, 1280×720, AMD Radeon via `ANGLE (AMD, ... Direct3D11)`, never SwiftShader.

Checks that pass:

- cold start bridge, reload bridge, second iframe launch, retry stop, single listener boot;
- Beta ↔ Classic switching through the same bridge message path the HUD uses, without
  moving Kira; six rapid switches confirmed, then locomotion still works;
- Beta persistence plus `code-mystery-progress-v1`/`code-mystery-alchemy-v1` preservation
  across a reload;
- WASD direction validated against the live camera yaw (the old axis-only check was
  frame/camera dependent and failed intermittently), run, jump, landing back to `Idle`;
- 20 s continuous walk and 20 s run with looping clips and a recorded video;
- camera: rotates only while LMB is held, stops on release, free-pointer motion does not
  rotate, wheel zoom works, no pointer lock, no sandbox bypass;
- in-game book and settings HUD clicks do not rotate the camera;
- all eight lessons open from `quest_request` and close, with progress unchanged;
- artifact interaction at the Star Bridge lesson marker (E opens the existing lesson).

Evidence: `docs/graphics/character-integration-8.2/` (`performance.json`,
`world-edge.png`, `babylon-before.png`, `movement-walk-run.webm`, `beta-gameplay.webm`).

## 5. Performance — six 60-second profiles

Method: identical route (walk/run north–south with continuous camera drag), 1280×720,
60 s measured after load and warm-up, first 60 `requestAnimationFrame` intervals
discarded, RAM from all Edge processes of the dedicated profile.

| Style | Profile | Avg FPS | 1% low | Min | Avg frame | p99 frame | RAM before→after | Load to ready | PCK |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Beta | Low | 39.8 | 29.9 | 2.2 | 25.13 ms | 33.5 ms | 1959 → 1925 MB | 74.6 s | 73.5 MB |
| Beta | Medium | 39.8 | 29.7 | 6.7 | 25.09 ms | 33.7 ms | 2002 → 2010 MB | 74.6 s | 73.5 MB |
| Beta | High | 39.1 | 29.9 | 2.1 | 25.57 ms | 33.4 ms | 2019 → 2000 MB | 74.6 s | 73.5 MB |
| Classic | Low | 60.1 | 58.8 | 49.8 | 16.63 ms | 17.0 ms | 1997 → 1980 MB | 74.6 s | 73.5 MB |
| Classic | Medium | 59.6 | 58.8 | 3.0 | 16.77 ms | 17.0 ms | 1981 → 1988 MB | 74.6 s | 73.5 MB |
| Classic | High | 59.3 | 58.1 | 3.2 | 16.86 ms | 17.2 ms | 1988 → 1960 MB | 74.6 s | 73.5 MB |

Full record: `docs/graphics/character-integration-8.2/performance.json`.

Interpretation, stated honestly:

- Classic holds ~60 FPS on all three profiles (Medium 1% low 58.8).
- **Beta does not reach 60 FPS**: it settles at ~39–40 FPS with a 1% low of ~29.7–29.9,
  i.e. it just meets the "stable 30 FPS Medium" target and misses the desirable 60 FPS.
  The Beta models add ~8.5 ms per frame on this integrated AMD GPU.
- Occasional long frames appear (Beta max 150–466 ms, Classic max 20–333 ms). They occur
  around profile changes and WebAssembly/GC hiccups; they are included in the minimum, not
  hidden.
- Cold load to a ready bridge is ~74.6 s in the dev server, dominated by the 73.5 MB PCK
  served by Vite plus WebAssembly instantiation. This is a real user-facing cost.

## 6. Web export size

`public/godot/index.pck` = **73,560,140 bytes (~70.1 MiB)**. The 50 MB target was **not**
met.

What was measured:

| Variant | PCK size |
| --- | --- |
| Baseline (8.1) | 73,576,760 B |
| `exclude_filter="tests/*"` (kept) | 73,543,116 B |
| `vram_texture_compression/for_desktop=true` | 121,689,100 B |
| Re-import base colour+normal as S3TC + mipmaps | 121,689,100 B (both lossless and S3TC land in the pack) |
| Final (capture helper + tests excluded) | 73,560,140 B |

Composition of the imported data: 49 colour textures (~33.4 MB), 10 normal maps
(~28.5 MB), 8 ORM maps (~5.2 MB). The Compatibility renderer needs uncompressed textures
for Web, and Godot's VRAM-compression path packs both the lossless `.ctex` and the
`.s3tc.ctex`, which nearly doubles the pack. Reaching <50 MB therefore requires reducing
texture resolution or dropping normal maps, which visibly degrades the world. That was
**not** done without approval; it is the recommended follow-up (asset budget task, with
before/after captures).

## 7. Visual diagnostics

See `docs/graphics/character-integration-8.2/visual-diagnostics.md`. Nine 1280×720
captures plus a 60 s Beta gameplay video. 14 concrete art defects are listed (zero-
thickness cape, floating hair locks, oversized/offset eyes, gorget clipping, duplicate
sleeve shells, flat wings with backface shading mismatch, wing/arch intersection, weak
portal proximity highlight, missing contact shadows, and more). No geometry was rebuilt.

## 8. Regression

| Check | Result |
| --- | --- |
| `npm.cmd test` (35 tests, 8 lesson suites) | pass |
| `npm.cmd run build` | pass (5.68 MB JS chunk warning only) |
| Godot headless import | pass |
| `--test-character-style` | pass, `pixel_emotions=8`, `switching_leaks=none` |
| `--test-world-quality` | pass, 8 interactive artifacts |
| `--test-movement` | pass (WASD, run, jump, collisions, loops) |
| `--test-alchemy-lab` | pass |
| `--test-crystal-garden` | pass |
| `--test-star-bridge` | pass |
| Web export | pass |
| Edge smoke (8.2 runner) | pass |

## 9. Limitations / open items

- Beta FPS is 39–40, not 60; the 1% low is 29.7–29.9, so Medium is at the edge of the
  30 FPS target. An optimisation pass on the Beta materials/skin is required for 60.
- PCK is 73.5 MB; a sub-50 MB build needs a texture-resolution decision.
- Cold start is ~75 s in the dev server; it is dominated by the PCK size.
- One artifact interaction is exercised in the browser; the remaining seven are covered by
  the engine-level `world_quality_test`, not by walking to each artifact in Edge.
- `LessonMovie.vue` keeps its pre-existing unmount cleanup (`onUnmounted(pause)` →
  `stopVoice()`); no change was needed there.
