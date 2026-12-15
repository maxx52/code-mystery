# Character Integration 8.2 — Visual Diagnostics

Captures were produced by the game itself, not by a separate renderer:

```powershell
& 'D:\Tools\Godot\Godot_v4.7.2-stable_win64.exe' --path godot --resolution 1280x720 `
  -- --capture-character-diagnostics=<absolute path>\renders
```

The capture routine forces the Beta characters, freezes physics/`_process`, places the
camera through the normal `CameraPivot/SpringArm3D` rig and saves nine 1280×720 PNGs.
HUD FPS values in these images are not performance measurements (the window is
unfocused during an automated capture).

| File | Content |
| --- | --- |
| `renders/01-kira-beta-front.png` | Kira Beta, front, courtyard |
| `renders/02-kira-beta-back.png` | Kira Beta, back |
| `renders/03-kira-beta-side.png` | Kira Beta, profile |
| `renders/04-kira-beta-face.png` | Kira Beta, face close-up |
| `renders/05-pixel-beta-face.png` | Pixel Beta, face close-up |
| `renders/06-pixel-beta-flight.png` | Pixel Beta, flight pose |
| `renders/07-kira-beta-walking.png` | Kira Beta, mid-stride `Walk` |
| `renders/08-artifact-interaction.png` | Portal artifact proximity state with Kira |
| `renders/09-characters-near-academy.png` | Kira and Pixel in front of the Academy |
| `beta-gameplay.webm` | 60-second real Beta gameplay recording (Edge, Medium profile) |

## Concrete art defects (no geometry rebuilt)

Severity: **high** = reads as broken in normal play, **medium** = noticeable at gameplay
distance, **low** = visible only in close-ups.

### Kira Beta

1. **High — the cape is a zero-thickness plane.** In `03` the cape collapses to a thin
   diagonal ribbon that hangs away from the hip; in `02` it merges with the skirt with no
   fold or edge, so it reads as a flat overlay instead of cloth.
2. **Medium — hair blocks and floats.** In `04` the bang geometry forms a solid dark band
   over the brow that hides the eyebrows, and both side locks stand off the cheeks with a
   visible gap. In `01` the locks clip through the gold collar.
3. **Medium — face features read as decals.** Irises sit slightly outward in oversized
   sclera with no lids or lashes (`04`), the nose is a saturated orange sphere that does
   not follow the skin shading, and the blush circles have hard edges.
4. **Medium — the gold gorget cuts into the jaw and neck.** The collar is a rigid ring with
   a glowing yellow blob on the chest; it does not follow the neckline (`01`, `04`).
5. **Medium — shoulders/sleeves show duplicate surfaces.** The upper sleeve overlaps the
   torso with two coplanar purple shells and a faceted shoulder cap (`01`, `04`). No arm or
   hand is visible from behind or in profile (`02`, `03`).
6. **Low — accessories are unshaded primitives.** The hip pouch is a smooth orange sphere
   and the belt gem is a flat cyan disc with no setting (`01`, `03`).
7. **Medium — skirt trim and hem.** The gold hem line is uneven and stops at the back, and
   the hem silhouette is serrated (`01`–`03`). In `07` the boot intersects the skirt with
   no clearance.
8. **Medium — no ground contact.** Boots are single blocks without heel or ankle, and with
   no contact shadow or ambient occlusion they appear to hover above the paving
   (`01`, `07`, `09`). Medium profile disables sun shadows by design, so this affects every
   default-quality session.

### Pixel Beta

9. **Medium — wings are flat panels.** Both wings are single quads with one white stripe;
   in `05` the far wing shows a lighter triangle where its back face catches the light.
   The wing roots have a dark seam against the body.
10. **Medium — wings intersect world geometry.** Standing at the portal artifact, the right
    wing passes through the stone arch (`01`, `08`).
11. **Medium — face proportions.** The eyes are oversized blue ovals without lids; the
    mouth is a thin dark line with two embedded white teeth and no jaw separation (`05`).
12. **Low — belly patch and horns.** The tan belly is a separate oval with a hard edge, the
    horns/ears are asymmetric cones, and the scale texture used on the crest is absent on
    the face, so the pattern density changes abruptly at the muzzle (`05`, `06`).

### Interaction and presentation

13. **Medium — the portal proximity response is low contrast.** `08` shows only a handful
    of 2–3 px sparks and a thin violet ring that clips into the stone arch; there is no
    readable highlight on the artifact itself, and Kira occludes the artifact centre when
    she stands at interaction distance.
14. **Low — characters lack ambient grounding.** No contact shadow or AO decal is drawn
    under either character on any profile.

None of these findings require new geometry to describe; they are material, skinning,
silhouette and composition issues in the existing Beta assets.
