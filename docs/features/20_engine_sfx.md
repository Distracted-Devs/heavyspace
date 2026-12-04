# engine_sfx
Started 2026-12-03. The live phase is in `.claude/bin/feature status`.

## Idea
"I've added a new sfx for the engine in resources/audio/sfx/engine
(engine_01.wav). Play this when creating a new engine particle (at most 1
playing at a time) and as the rate increases, increase the pitch and tempo up
to some maximum. Give me access to the max, rate delay, volume attenuation,
etc. Also add pitch and attenuation variation and give me access to those
parameters"

## Prototype log
One line per iteration: what changed and what the user said about it.
- v1: engine sound on each counted particle spawn (one at a time), pitch,
  tempo, gap and volume scaled by particle rate. User tuned idle_pitch 1.0,
  max_pitch 2.0, idle_interval 0.1, volume 2 to 5 dB, and said: "Only play the
  engine sound when boosting". v2: sounds only start while the boost input is
  above `boost_threshold`, with optional `stop_on_release`. User: "Okay undo
  that". v3: back to v1, playing on every particle spawn, boost or not.

## Accepted behaviour
Filled in before acceptance. This is the spec for the rewrite: the behaviours
to keep, the tuned values the user liked, and what was tried and dropped.

- The engine sound, `resources/audio/sfx/engine/engine_01.wav`, plays when
  the ship's engine particles create a new particle. The particles run on the
  GPU, so creation is counted from the emitter's rate: amount × amount ratio
  × speed scale ÷ lifetime particles a second, while it's emitting.
- At most one engine sound plays at a time. A particle while it plays starts
  nothing, and the playing sound always finishes.
- The rate drives a 0 to 1 level: the rate, smoothed over `rate_delay`,
  divided by the emitter's full rate and shaped by `rate_curve`. As the
  level rises:
  - pitch (and so tempo) goes from the idle pitch up to the max pitch;
  - the smallest gap between sound starts shrinks from the idle interval to
    the full interval;
  - volume goes from the idle volume to the full volume.
- Each sound gets a random pitch shift within ± the pitch variation, and
  plays quieter by a random 0 to the max attenuation.
- No sound starts while the particles are off (frozen or warping).
- Plays on the `SFX` bus, and works across scene changes.
- Tuned values: rate delay 0.1 s, full rate the emitter's own (0), rate curve
  1, pitch 1.0 to 2.0, interval 0.1 to 0 s, volume +0.5 to +5 dB, pitch
  variation ±0.5 semitones, max attenuation 3 dB.
- Tried and dropped:
  - Only playing while boosting: undone, it plays at idle thrust too.
  - Cutting off the playing sound on a new particle (`restart_if_playing`):
    not used.
  - The on-screen readout was for tuning only.

## Decision
- 2026-12-04: done. The prototype was deleted.
- 2026-12-03: accepted, moving to the rewrite.

## Contracts
Agreed with the user during the rewrite, one `### Name (`scripts/<path>.gd`)`
entry per API, before that API is written. The user agreed the split and
these contracts on 2026-12-03.

### EngineSound (`scripts/effects/audio/engine_sound.gd`)
- Exports `particles: GPUParticles3D` and `sound: SoundPool`, then
  `rate_delay` (0.1 s), `full_rate` (0: the emitter's own maximum) and
  `rate_curve` (1); `idle_pitch` (1.0) and `max_pitch` (2.0);
  `idle_interval` (0.1 s) and `full_interval` (0 s); `idle_volume_db`
  (+0.5) and `full_volume_db` (+5). The pitch variation (0.5), attenuation
  (3 dB) and polyphony (1) live on the `SoundPool`.
- `emission_rate() -> float` is the particles a second the emitter creates:
  amount × amount ratio × speed scale ÷ lifetime while it's emitting and
  visible, otherwise 0.
- `level` is the rate smoothed over `rate_delay` (0: instantly), divided by
  the full rate and raised to `rate_curve`.
- `update(delta)` counts the particles created over `delta`. On an update
  that creates at least one, it sets the pool's `pitch_scale`, `volume_db`
  and `min_interval` from `level` (idle to max/full) and calls
  `sound.play()` once. `_process` calls it.
- Pre-conditions: `particles` must be set and `delta` must not be negative.
  Delays, intervals and `full_rate` must not be negative; pitches and
  `rate_curve` must be positive. A bad value is reported and ignored. With no
  `sound` it does nothing, quietly.
- Invariants: at most one `play()` an update, none while the particles are
  off, and `level` stays within [0, 1].

## Steps
The rewrite's steps, each with a **Done:** line. Ticked (✅) when done.

### 20.1 SoundPool base pitch ✅
- `pitch_scale` on `SoundPool`; its contract is in `19_collect_sfx.md`.
- **Done:** `tests/audio/test_sound_pool.gd` checks pitch stays within the
  variation around `pitch_scale`, a voice stays busy for its sound at that
  pitch, and a non-positive `pitch_scale` is reported.

### 20.2 EngineSound on the player ✅
- `scripts/effects/audio/engine_sound.gd`, with a child `SoundPool` playing
  `engine_01.wav`, on `player.tscn` beside `ThrustEffect`.
- **Done:** `tests/effects/audio/test_engine_sound.gd` checks a steady
  emitter starts sounds, a stopped one starts none, a higher rate gives a
  higher level, pitch and volume and a shorter gap, `rate_delay` holds back
  the level, and bad values are reported.

## Performance evaluation
The load measured, the budget, and each option weighed:

| Option | Before (ms) | After (ms) | Flexibility cost | Decision |
| ------ | ----------- | ---------- | ---------------- | -------- |
| None needed | 0.003 | — | — | No optimisation |

Load: the player's one `EngineSound` and its one-voice `SoundPool`, with
the real thrust emitter's settings (90 particles, 0.8 s lifetime) and the
amount ratio swept from idle to full. `benchmarks/engine_sfx/bench.gd` times
600 updates after a 60-frame warm-up:

| Contracts | Mean (ms) | p95 (ms) | Worst (ms) |
| --------- | --------- | -------- | ---------- |
| On | 0.0032 | 0.004 | 0.039 |
| Off | 0.0030 | 0.004 | 0.019 |

That's about 0.02% of the 16.6 ms frame. Mixing runs on the audio thread,
outside the frame budget, and the feature adds two nodes and one
`AudioStreamPlayer` to the player. There's nothing worth trading flexibility
for, so no optimisation was applied (2026-12-03).

Harness note: once `timeout` was installed, the smoke check reported a
`DummyShader ... leaked at exit` error that was already on the committed tree.
It comes from the thrust particles (`scenes/effects/thrust.tscn`) in
Godot 4.7.2's headless dummy renderer. With the user's agreement,
`.claude/hooks/checks.sh` now ignores that one exit message.
