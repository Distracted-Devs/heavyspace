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

## Accepted behaviour
Filled in before acceptance. This is the spec for the rewrite: the behaviours
to keep, the tuned values the user liked, and what was tried and dropped.

## Decision

## Contracts
Agreed with the user during the rewrite, one `### Name (`scripts/<path>.gd`)`
entry per API, before that API is written.

## Steps
The rewrite's steps, each with a **Done:** line. Ticked (✅) when done.

## Performance evaluation
The load measured, the budget, and each option weighed:

| Option | Before (ms) | After (ms) | Flexibility cost | Decision |
| ------ | ----------- | ---------- | ---------------- | -------- |
