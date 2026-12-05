# warp_motion_lines
Started 2026-12-05. A direct change: the tree had outstanding changes, so it
didn't go through `.claude/bin/feature start` or a prototype.

## Idea
Replace the warp's radial blur with a gaussian screen warp by
HalconVengador, pulling the screen in on a warp in and pushing it out on a
warp out, and add motion lines on top: "use this motion lines effect (but
keep the colour to what we have)", a screen-space shader by Haizlbliek
drawing short dashes on radial lines streaming out from a centre.

## Accepted behaviour
- Gaussian warp: the shader's maths is kept as given, an offset of `(uv −
  centre) × gauss × power`, ported to a `canvas_item` shader and centred on
  the ship on screen. Power 0 is the normal screen; above 1 the middle
  folds into the "eye" the user wants (their preview: sigma 0.34, power
  1.2). A warp in goes from full power to 0, a warp out from 0 to full
  power. Sigma is fixed at 0.34.
- Motion lines: the shader's maths is kept as given, 64 angular slots per
  radian, each with a random start radius past `clip_position` (0.2) and
  dashes moving outward at `speed_scale` (16), about 2% of cells lit. They
  show only during the warp, fade with the warp intensity, are centred on
  the ship on screen and use the speed lines' colour (0.8, 0.9, 1.0).
  Taken out of the level afterwards: the user didn't want lines on the
  warp. The effect and its shader stay, unused.
- The boost keeps its radial blur. The warp no longer blurs, and the radial
  blur's warp aberration is off in the level (`warp_aberration` 0).
- Chromatic aberration is a separate post-process effect, layered on top of
  the whole warp (distortion and motion lines) and easing with the warp.
- The 3D speed lines don't react to the warp.
- The warp's fade to black starts later (`fade_start` 0.8), so the
  distortion isn't hidden under it.

## Decision
- 2026-12-05: agreed with the user, built as a direct change.

## Contracts
Agreed with the user on 2026-12-05.

### WarpDistortionEffect (`scripts/effects/warp_distortion_effect.gd`)
- A `CanvasLayer` under the HUD (layer −1) with a `BackBufferCopy` of the
  viewport and then a full-screen `rect` running
  `resources/shaders/warp_distortion.gdshader`. The rect ignores the mouse
  and starts hidden. In the level it follows `RadialBlurEffect`, so it
  distorts the blurred frame.
- Exports `warp_effect: WarpEffect`, `camera: Camera3D` and `focus: Node3D`
  (the ship's mesh) (Components); `gaussian_sigma` in [0.1, 1] (0.34),
  and `warp_in_power` (1.2) and `warp_out_power` (1.2), either sign
  (Distortion). A bad sigma is reported and ignored.
- `update()` (each frame) requires the three components. `power` is
  `warp_in_power ×` the warp intensity on a warp in and `warp_out_power ×`
  it on a warp out, so a warp in eases from full power to 0 and a warp out
  from 0 to full power.
- The rect shows only while `power` isn't 0, and the shader's `power` and
  `gaussian_sigma` match the effect's. The distortion is centred on the
  focus on screen, kept where it was while the focus is behind the camera.
- Invariant: `|power|` is at most the playing direction's `|power|`.

### MotionLinesEffect (`scripts/effects/motion_lines_effect.gd`)
- A `CanvasLayer` under the HUD (layer −1) with a full-screen `rect`
  running `resources/shaders/motion_lines.gdshader`. The rect ignores the
  mouse and starts hidden. In the level it follows `WarpDistortionEffect`,
  so the lines aren't distorted.
- Exports `warp_effect: WarpEffect`, `camera: Camera3D` and `focus: Node3D`
  (the ship's mesh) (Components); `speed_scale > 0` (16),
  `clip_position` in [0, 1] (0.2), `max_alpha` in [0, 1] (1) and `colour`
  (the speed lines' colour) (Lines). A bad value is reported and ignored.
- `update()` (each frame) requires the three components. `opacity` is
  `max_alpha ×` the warp intensity.
- The rect shows only while `opacity` isn't 0. The shader's `opacity`,
  `speed_scale` and `clip_position` and the rect's colour match the
  effect's. The lines are centred on the focus on screen, kept where they
  were while the focus is behind the camera.
- Invariant: `opacity` in [0, `max_alpha`].

### ChromaticAberrationEffect (`scripts/effects/chromatic_aberration_effect.gd`)
- A `CanvasLayer` under the HUD (layer −1) with a `BackBufferCopy` of the
  viewport and then a full-screen `rect` running
  `resources/shaders/chromatic_aberration.gdshader`: red sampled outward and
  blue inward from a centre by `(uv − centre) × amount`, green unmoved. The
  rect ignores the mouse and starts hidden. In the level it comes last,
  after `WarpDistortionEffect`, so it splits the whole warp frame.
- Exports `warp_effect: WarpEffect`, `camera: Camera3D` and `focus: Node3D`
  (the ship's mesh) (Components); `max_amount ≥ 0` (0.015) (Aberration). A
  bad value is reported and ignored.
- `update()` (each frame) requires the three components. `amount` is
  `max_amount ×` the warp intensity, so a warp in eases from full to 0 and a
  warp out from 0 to full.
- The rect shows only while `amount > 0`, and the shader's `amount` matches
  the effect's. The split is centred on the focus on screen, kept where it
  was while the focus is behind the camera.
- Invariant: `amount` in [0, `max_amount`].

### RadialBlurEffect (changed, see [game feel](17_game_feel.md))
- `warp_blur` is removed: `strength` is the boost blur alone. The warp
  still sets `aberration` (`warp_aberration ×` the intensity).

## Steps
The steps, each with a **Done:** line. Ticked (✅) when done.

### 24.1 Warp distortion ✅
- `resources/shaders/warp_distortion.gdshader` and
  `scripts/effects/warp_distortion_effect.gd`, in the level after
  `RadialBlurEffect`.
- **Done:** `tests/effects/test_warp_distortion_effect.gd` checks it's
  hidden without a warp, eases each direction's power between full and 0,
  is centred on the focus, keeps `power` within bounds, and reports missing
  components and bad settings.

### 24.2 Radial blur drops the warp blur ✅
- `warp_blur` removed from `RadialBlurEffect` and the level.
- **Done:** `test_radial_blur_effect.gd` checks a warp splits the colours
  but doesn't blur.

### 24.3 Warp motion lines ✅
- `resources/shaders/motion_lines.gdshader` and
  `scripts/effects/motion_lines_effect.gd`, in the level after
  `WarpDistortionEffect`.
- **Done:** `tests/effects/test_motion_lines_effect.gd` checks the lines
  are hidden without a warp, fade with the warp in both directions, are
  centred on the focus, keep `opacity` within bounds, and report missing
  components and bad settings.

### 24.4 Credits ✅
- `README.md` credits HalconVengador for the gaussian warp shader and
  Haizlbliek for the motion lines shader.
- **Done:** both credits are in the README.

### 24.5 Warp chromatic aberration ✅
- `resources/shaders/chromatic_aberration.gdshader` and
  `scripts/effects/chromatic_aberration_effect.gd`, in the level after
  `MotionLinesEffect`.
- **Done:** `tests/effects/test_chromatic_aberration_effect.gd` checks it's
  hidden without a warp, eases with the warp in both directions, is centred
  on the focus, keeps `amount` within bounds, and reports missing
  components and bad settings.

### 24.6 No speed lines on the warp ✅
- The level's `SpeedLinesEffect` loses its `warp_effect`, so the 3D speed
  lines don't stream on the warp (the ship is frozen on a warp out, so
  they're hidden).
- **Done:** the level has no `warp_effect` on `SpeedLinesEffect`.

### 24.7 No motion lines on the warp ✅
- `MotionLinesEffect` removed from the level; the script, shader and tests
  stay.
- **Done:** the level has no `MotionLinesEffect`.
