# collect_sfx
Started 2026-12-02. The live phase is in `.claude/bin/feature status`.

## Idea
"I've added collect_01 -> collect_03.wav files at
resources/audio/sfx/collect. Add them so that they play whenever some mass is
collected. Choose one at random with no pitch variation."

## Prototype log
One line per iteration: what changed and what the user said about it.
- v1: random collect sound (no pitch change) when the ship finishes absorbing a
  body, on Master, polyphony 8. User: "It's not playing?" Fix: the player
  node was the current scene and got freed on the first scene change.
- v2: sounds played but cut each other off. User: "Always finish playing the
  sound but respect the polyphony parameter", and added collect_04. Now a pool
  of `max_polyphony` players: each sound plays to the end, and a pickup with
  every voice busy is skipped. Loads every `collect_*.wav` in the folder.
- v3: user asked to temporarily hear the sounds up an octave. Added a fixed
  `pitch_scale` export (2.0), the same for every sound.
- v4: user: "eg 20 sounds play very quickly all nearly at once." Asked for 8
  queues, each up to 4 long. Now `max_polyphony` voices, each with a queue of
  up to `max_queue_length` waiting sounds: an idle voice plays at once,
  otherwise the sound waits on the shortest queue, and it's dropped when every
  queue is full.
- v5: user asked for random attenuation. Each sound plays quieter than
  `volume_db` by a random 0 to `max_attenuation_db` (6 dB).
- v6: user: "The sounds need a maximum rate to play. When you go fast it's way
  to quick", then "And add a random pitch". Every pickup now joins a queue,
  and a sound only starts once `min_interval` (0.08 s) has passed since the
  last one. Each sound is also shifted by a random ±`pitch_variation_semitones`
  (1) around `pitch_scale`, replacing the original "no pitch variation".
- v7: user: "I'm happy with it now." Removed the queue, multiple-sound
  support and `pitch_scale`, which they didn't use. Kept volume, attenuation,
  pitch variation, polyphony and min interval at their tuned values.

## Accepted behaviour
Filled in before acceptance. This is the spec for the rewrite: the behaviours
to keep, the tuned values the user liked, and what was tried and dropped.

- A collect sound plays each time the ship finishes absorbing a body: when
  `AbsorbEffect.absorbed` fires, the same moment as the pickup rumble.
- One sound, `resources/audio/sfx/collect/collect_02.wav`.
- Each play gets a random level and pitch: quieter than the volume by
  0 to the max attenuation, and shifted by up to ± the pitch variation in
  semitones.
- Up to `max_polyphony` sounds play at once, each with its own level and
  pitch, and every sound plays to the end. A pickup while every voice is busy
  plays nothing.
- A sound can't start within `min_interval` of the last one starting. A
  pickup sooner than that plays nothing, so a fast burst of pickups doesn't
  turn into a wall of sound.
- It works across scene changes: restarts, the shop and new levels.
- Tuned values: volume +5 dB, max attenuation 2 dB, pitch variation
  2 semitones, polyphony 5, min interval 0.05 s.
- The prototype plays on the Master bus. The rewrite should decide whether sound effects get their own bus, like
  `Music`.
- Tried and dropped:
  - Several sounds picked at random: the user settled on one.
  - A single player: changing its sound cut off the one already playing.
  - Per-voice queues, so fast pickups waited their turn: not used.
  - A fixed pitch offset (an octave up): not used.

## Decision
- 2026-12-02: done. The prototype was deleted.
- 2026-12-02: accepted, moving to the rewrite.

## Contracts
Agreed with the user during the rewrite, one `### Name (`scripts/<path>.gd`)`
entry per API, before that API is written. The user agreed the split and
these contracts on 2026-12-02, with an `SFX` bus and a voice counting as busy
for its sound's length at its pitch.

### SoundPool (`scripts/audio/sound_pool.gd`)
- A reusable player for one-shot sound effects, not tied to pickups.
- Exports `stream`, `bus` (`&"SFX"`), `volume_db` (+5),
  `max_attenuation_db` (2), `pitch_variation_semitones` (2),
  `max_polyphony` (5) and `min_interval` (0.05 s).
- `pitch_scale` (1.0, set by code; added by `20_engine_sfx.md`) is the base
  pitch. It must be positive.
- `play() -> bool` starts the stream on a free voice at a random level in
  `[volume_db − max_attenuation_db, volume_db]` and a random pitch of
  `pitch_scale` shifted within ± `pitch_variation_semitones`, and returns
  `true`.
- It returns `false` and plays nothing when less than `min_interval` has
  passed since the last start, or when all `max_polyphony` voices are busy.
- Pre-conditions: `play()` requires a `stream`. `bus` must exist in the
  layout, `volume_db` must be finite, the attenuation, pitch variation and
  interval must not be negative, and `max_polyphony` must be at least 1. A
  bad value is reported and ignored.
- Invariants: never more than `max_polyphony` sounds at once, and a started
  sound is never cut off. A voice stays busy until its sound ends: the
  stream's length divided by the voice's pitch.
- `advance(delta)` moves its clock on, and `_process` calls it. It pauses
  with the game.

### PickupSound (`scripts/effects/audio/pickup_sound.gd`)
- Exports `absorb_effect: AbsorbEffect` and `sound: SoundPool`.
- Each `absorbed` calls `sound.play()` once. With no `sound` it does nothing,
  quietly. It knows nothing about polyphony or rate.

## Steps
The rewrite's steps, each with a **Done:** line. Ticked (✅) when done.

### 19.1 SFX bus ✅
- `default_bus_layout.tres`: an `SFX` bus sending to Master.
- **Done:** the project imports and the smoke run passes.

### 19.2 SoundPool ✅
- `scripts/audio/sound_pool.gd`.
- **Done:** `tests/audio/test_sound_pool.gd` checks a play starts a voice,
  plays inside the interval are refused and after it allowed, a full pool
  refuses and frees a voice when its sound ends, level and pitch stay in
  range, and bad values are reported.

### 19.3 PickupSound on the player ✅
- `scripts/effects/audio/pickup_sound.gd`, with a child `SoundPool` playing
  `collect_02.wav`, on `player.tscn` beside `PickupRumble`.
- **Done:** `tests/effects/audio/test_pickup_sound.gd` checks each absorb
  tries one play, and no sound is quiet.

## Performance evaluation
The load measured, the budget, and each option weighed:

| Option | Before (ms) | After (ms) | Flexibility cost | Decision |
| ------ | ----------- | ---------- | ---------------- | -------- |

Skipped by the user on 2026-12-02 as unnecessary. Each frame the feature
updates at most five voice timers in one `SoundPool`, and the interval and
polyphony cap it at 20 sound starts a second. Mixing runs on the audio
thread, outside the frame budget. The player gains two nodes, plus up to five
`AudioStreamPlayer`s created on demand and reused.
