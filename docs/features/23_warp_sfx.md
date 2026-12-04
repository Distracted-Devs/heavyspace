# warp_sfx
Started 2026-12-04. The live phase is in `.claude/bin/feature status`.

## Idea
"I've added a warp in/out sound. Add them to the game." The sounds are
`resources/audio/sfx/warp/warp_in_01.wav` and `warp_out_01.wav` (0.83 s each;
the warp effect lasts 1.5 s).

## Prototype log
1. First version: warp in plays as the level starts its warp in, warp out as
   the warp out starts, both on the SFX bus at 0 dB with no delay. Accepted
   as is.

## Accepted behaviour
- Warp in: `warp_in_01.wav` plays once when the level's warp in starts.
- Warp out: `warp_out_01.wav` plays once when the warp out starts, and keeps
  playing while the shop opens and pauses the tree.
- Both on the SFX bus at 0 dB, no delay, no pitch variation.
- The title screen's background level doesn't warp in, so it stays silent.
- Untried: delaying warp out so it ends with the fade (about 0.67 s).

## Decision
- 2026-12-04: done. The prototype was deleted.
- 2026-12-04: accepted, moving to the rewrite.

## Contracts
Agreed with the user during the rewrite, one `### Name (`scripts/<path>.gd`)`
entry per API, before that API is written. The user agreed the split and
these contracts on 2026-12-04.

### WarpEffect (changed, see [game loop](12_game_loop.md))
- `started(inward: bool)` is emitted once by each `play()` (false) and
  `play_in()` (true) that starts, after `playing` and `playing_in` are set.
  A refused start doesn't emit it.

### WarpSound (`scripts/effects/audio/warp_sound.gd`)
- Exports `warp_effect: WarpEffect`, `in_sound: SoundPool` and
  `out_sound: SoundPool`.
- Each `started(true)` plays `in_sound` once and each `started(false)` plays
  `out_sound` once. A missing pool is quiet.
- It connects when `warp_effect` is set, so it hears a warp in started from
  the effect's own `_ready`. Swapping `warp_effect` stops it listening to
  the old one.
- Invariant: it processes with `PROCESS_MODE_ALWAYS`, so the warp out keeps
  playing and its voice frees once the shop pauses the tree.

## Steps
The rewrite's steps, each with a **Done:** line. Ticked (✅) when done.

### 23.1 WarpEffect announces its start ✅
- `started(inward)` on `scripts/effects/warp_effect.gd`.
- **Done:** `test_warp_effect.gd` checks play and play_in each emit it once
  with the right direction, and a refused start doesn't.

### 23.2 WarpSound ✅
- `scripts/effects/audio/warp_sound.gd`.
- **Done:** `tests/effects/audio/test_warp_sound.gd` checks each direction
  plays its own pool once, a missing pool is quiet, swapping the effect
  stops listening, and it processes while paused.

### 23.3 Wire the level ✅
- A `WarpSound` beside `WarpEffect` in `generated_level.tscn`, with `In` and
  `Out` `SoundPool`s at 0 dB, no attenuation and no pitch variation.
- **Done:** the smoke run passes and the warp sounds play in game.

## Performance evaluation
The load measured, the budget, and each option weighed:

| Option | Before (ms) | After (ms) | Flexibility cost | Decision |
| ------ | ----------- | ---------- | ---------------- | -------- |

Skipped by the user on 2026-12-04 as unnecessary. Each frame the feature
advances the voice timers of two `SoundPool`s, each capped at one voice.
Sounds only start twice a run (warp in and warp out), and mixing runs on the
audio thread, outside the frame budget.
