# boost_sfx
Started 2026-12-04. The live phase is in `.claude/bin/feature status`.

## Idea
"I've added a boost sfx in resources/audio/sfx/boost. Add this when boost but
add a LPF and pitch increase at the beginning and ease it up based on
remaining fuel (have a min LPF and max LPF setting). When boost finished then
ease off the LPF with some rate. The SFX will also need to be loopable so
crossfade into itself with current LPF and pitch settings."

## Prototype log
One line per iteration: what changed and what the user said about it.
- v1: looping boost sound through a low-pass filter on its own bus. Cutoff
  and pitch ease up from low at the start of a boost towards a target set by
  the fuel used, and ease back down while the sound fades out on release.
  Two voices crossfade at the loop point, sharing the filter and pitch. The
  user tuned volume -20 dB, fade in 1 s, fade out 2 s and max pitch 1.7, and
  accepted it.

## Accepted behaviour
Filled in before acceptance. This is the spec for the rewrite: the behaviours
to keep, the tuned values the user liked, and what was tried and dropped.

- The boost sound, `resources/audio/sfx/boost/boost_01.wav`, loops while
  the player boosts: the boost input is above a threshold and there's fuel
  in the tank. Letting go or running dry ends the boost.
- It plays through a low-pass filter. The cutoff and pitch each ease
  towards a target at their own attack rate. The target is set by the fuel
  used (1 − fuel ÷ tank, shaped by a curve), from the min cutoff and pitch
  with a full tank to the max with an empty one. So a boost opens with a
  sweep up from the release values, and keeps rising as the tank drains.
- The cutoff eases in log space, so the sweep sounds even across octaves.
- When the boost ends, the cutoff and pitch ease down to their release
  values at their release rates, while the volume fades out linearly.
  Once it's silent the sound stops. Boosting again before then carries on
  from the current state, without restarting the sound.
- The volume fades in linearly when a boost starts.
- The loop crossfades into itself: near the loop end, a second voice
  starts at the loop start, and the two crossfade with equal power over
  the crossfade time (in real time, so pitch is taken into account). Both
  voices share the current filter and pitch. The first play of a boost
  starts at the beginning of the sample (the intro).
- Plays on its own bus, which feeds `SFX`.
- Tuned values: threshold 0.1; volume −20 dB, fade in 1 s, fade out 2 s;
  cutoff min 400 Hz, max 8000 Hz, release 200 Hz, resonance 0.5, fuel curve
  1, attack rate 4/s, release rate 3/s; pitch min 0.9, max 1.7, release 0.8,
  attack rate 4/s, release rate 2/s; loop start 0, loop end the sample's
  end, crossfade 0.5 s, intro on.
- Tried and dropped: the on-screen readout was for tuning only.

## Decision
- 2026-12-04: done. The prototype was deleted.
- 2026-12-04: accepted, moving to the rewrite.

## Contracts
Agreed with the user during the rewrite, one `### Name (`scripts/<path>.gd`)`
entry per API, before that API is written. The user agreed the split and
these contracts on 2026-12-04.

### LoopPlayer (`scripts/audio/loop_player.gd`)
- A reusable player that loops one stream by crossfading it into itself
  over two voices. It knows nothing about boost.
- Exports `stream`, `bus` (`&"SFX"`), `volume_db` (−20), `loop_start` (0),
  `loop_end` (0: the stream's end), `crossfade_time` (0.5 s) and
  `play_intro` (true).
- `gain` (0 to 1) is the master fade and `pitch_scale` (1.0) the pitch
  both voices share. Code sets both.
- `start()` does nothing while it's playing. Otherwise it starts one voice
  from 0 (with `play_intro`) or from `loop_start`.
- `stop()` silences both voices at once.
- `is_playing()`, `sounding_count()` (0 to 2), `position` (seconds into
  the stream of the leading voice) and `voice_gains()` (each voice's
  linear gain) report its state.
- `advance(delta)` moves its own play clock on by `delta × pitch_scale`:
  a headless audio server doesn't move playback positions. Once the real
  time left before the loop end (÷ `pitch_scale`) is at most
  `crossfade_time`, the other voice starts at `loop_start`. The two
  crossfade with equal power over `crossfade_time`: the incoming voice at
  sin, the outgoing at cos, both × `gain` and at `volume_db`. When it
  ends, the old voice stops. `_process` calls it.
- Pre-conditions: `bus` must exist in the layout, `volume_db` must be
  finite, `loop_start` and `loop_end` must not be negative,
  `crossfade_time` and `pitch_scale` must be positive and `gain` within
  [0, 1]. A bad value is reported and ignored. `start()` requires a
  `stream`, a `loop_start` before the loop end, and a `crossfade_time`
  shorter than the loop region (loop end − `loop_start`). `delta` must not
  be negative.
- Invariants: at most two voices sound, and two only during a crossfade.
  The play position stays within [0, loop end].

### BoostSound (`scripts/effects/audio/boost_sound.gd`)
- Exports `flight_input: InputComponent`, `fuel: FuelComponent` and
  `loop: LoopPlayer`; `filter_bus` (`&"Boost"`) and `boost_threshold`
  (0.1); `fade_in_time` (1 s) and `fade_out_time` (2 s);
  `min_cutoff_hz` (400), `max_cutoff_hz` (8000), `release_cutoff_hz`
  (200), `resonance` (0.5), `fuel_curve` (1), `attack_rate` (4) and
  `release_rate` (3); `min_pitch` (0.9), `max_pitch` (1.7),
  `release_pitch` (0.8), `pitch_attack_rate` (4) and
  `pitch_release_rate` (2).
- `boosting` is true while the thrust input's size is above
  `boost_threshold` and there's fuel left.
- `fuel_used` is 1 − fuel ÷ tank, raised to `fuel_curve`.
- `update(delta)`:
  - when a boost starts and the loop isn't playing, calls `loop.start()`;
  - eases `cutoff_hz` towards its target in log space, and `pitch`
    linearly, by 1 − exp(−rate × delta). While boosting the targets go
    from the min to the max with `fuel_used`, at the attack rates;
    otherwise they're the release values, at the release rates;
  - moves `gain` linearly up over `fade_in_time` while boosting and down
    over `fade_out_time` otherwise. At 0 without a boost it calls
    `loop.stop()`;
  - writes the cutoff and resonance to the first low-pass filter on
    `filter_bus`, and the pitch and gain to the loop.
  `_process` calls it.
- Pre-conditions: `flight_input` and `fuel` must be set, and `delta` must
  not be negative. Cutoffs, pitches, rates, fade times and `fuel_curve`
  must be positive, `resonance` within [0, 1] and `boost_threshold` within
  [0, 1]. A bad value is reported and ignored. With no `loop` or no
  `filter_bus` it does nothing, quietly.
- Invariants: `gain` stays within [0, 1]; the cutoff stays between the
  lowest and highest of its three settings, and the pitch likewise. A boost
  that starts while the sound is fading out never restarts the loop.

## Steps
The rewrite's steps, each with a **Done:** line. Ticked (✅) when done.

### 21.1 Boost bus ✅
- A `Boost` bus in `default_bus_layout.tres`, sending to `SFX`, with an
  `AudioEffectLowPassFilter`.
- **Done:** the smoke run passes, and `tests/effects/audio/test_boost_sound.gd`
  checks the filter bus carries a low-pass filter.

### 21.2 LoopPlayer ✅
- `scripts/audio/loop_player.gd`.
- **Done:** `tests/audio/test_loop_player.gd` checks start plays one voice,
  a second start does nothing, the loop crossfades into itself at the
  right real time for its pitch, the crossfade is equal power and ends
  with one voice, stop silences both, and bad values are reported.

### 21.3 BoostSound on the player ✅
- `scripts/effects/audio/boost_sound.gd`, with a child `LoopPlayer` playing
  `boost_01.wav`, on `player.tscn` beside `EngineSound`.
- **Done:** `tests/effects/audio/test_boost_sound.gd` checks a boost starts
  the loop and fades it in, the cutoff and pitch rise with the fuel used,
  a release eases them down and fades out to a stop, a re-boost while
  fading doesn't restart, an empty tank ends the boost, and bad values are
  reported.

## Performance evaluation
The load measured, the budget, and each option weighed:

| Option | Before (ms) | After (ms) | Flexibility cost | Decision |
| ------ | ----------- | ---------- | ---------------- | -------- |
| None needed | — | — | — | No optimisation |

Not measured: the user decided on 2026-12-04 that no performance test was
needed. The feature adds one `BoostSound`, one `LoopPlayer` and two
`AudioStreamPlayer` voices to the player, with a few scalar updates a frame.
Mixing and the low-pass filter run on the audio thread, outside the frame
budget. No optimisation was applied.
