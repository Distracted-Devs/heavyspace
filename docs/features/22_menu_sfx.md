# menu_sfx
Started 2026-12-04. The live phase is in `.claude/bin/feature status`.

## Idea
"I've added menu sounds in resources/audio/sfx/menu. Add all 3 for menu and
shop options." The sounds are `menu_move`, `menu_select` and `menu_go_back`.

## Prototype log
1. First version: one node on `/root` that hooks every menu. Move plays when
   focus moves between visible controls (not on a menu's first focus). Select
   plays on any button press. Go back plays on Back buttons, and on cancel or
   pad B when that closes a page. Accepted as is.

## Accepted behaviour
- Three sounds on the SFX bus: move, select and go back, at 0 dB each.
- **Move:** plays when focus moves from one visible control to another, with
  ±0.5 semitones of pitch variation. No sound when a menu opens and grabs its
  first focus, or when focus moves as a result of a press or cancel in the
  same frame.
- **Select:** plays when any button is pressed: title, options toggles, pause
  menu, the shop's skill nodes (bought or not) and the warp button. No pitch
  variation.
- **Go back:** plays when a Back button is pressed, and when cancel
  (`ui_cancel`) or pad B actually closes a page or menu: title options to
  main, pause options to controls, unpause. Silent when cancel changes
  nothing, as in the shop. No pitch variation.
- Covers the title menu, pause menu and shop overlay, and keeps working
  while the tree is paused.
- Not covered: warping out of the shop with the `warp_out` action (no
  sound), and there is no "can't afford" sound.

## Decision
- 2026-12-04: done. The prototype was deleted.
- 2026-12-04: accepted, moving to the rewrite.

## Contracts
Agreed with the user during the rewrite, one `### Name (`scripts/<path>.gd`)`
entry per API, before that API is written. The user agreed the split and the
`UiSounds` contract on 2026-12-04.

### UiSounds (`scripts/audio/ui_sounds.gd`, `scenes/audio/ui_sounds.tscn`)
- Registered as the `MenuSfx` autoload, so it is never freed and a started
  sound survives a scene change (START, RESTART, QUIT, WARP).
- Exports `move_sound`, `select_sound` and `back_sound: SoundPool`, each with
  its own rate and polyphony. Tuned from the prototype: 0 dB, no
  attenuation, ±0.5 semitones on move and none on select and back.
- `move()`, `select()` and `back()` each try one play on their pool and
  return what `play()` returned. A missing pool returns `false`, quietly.
- Invariant: it processes with `PROCESS_MODE_ALWAYS`, so sounds play and
  voices free while the tree is paused (pause menu, shop).

### MenuSound (`scripts/ui/menu_sound.gd`)
Agreed with the user on 2026-12-04.
- A node inside a menu. Exports `menu: Node`, the root whose controls it
  watches, and `back_buttons: Array[BaseButton]`. `sounds: UiSounds`
  defaults to the `MenuSfx` autoload and can be injected.
- **Select:** pressing any `BaseButton` under `menu`, including buttons
  added later (the shop's skill nodes), calls `sounds.select()`. Buttons in
  `back_buttons` don't, because their menu emits `went_back` instead.
- **Back:** `went_back()` calls `sounds.back()`. Menus connect their
  `went_back` signal to it, and emit it before they move focus.
- **Move:** a focus change to a control under `menu` calls `sounds.move()`,
  only when the previous focus was a visible control under `menu` and no
  select or back from this `MenuSound` played in the same frame. A menu's
  first focus and the jump after a press or back are silent.
- With no `sounds` it is quiet.
- Pre-condition: `menu` must be set, or it is reported and hooks nothing.

## Steps
The rewrite's steps, each with a **Done:** line. Ticked (✅) when done.

### 22.1 UiSounds autoload ✅
- `scripts/audio/ui_sounds.gd` and `scenes/audio/ui_sounds.tscn` with three
  `SoundPool`s, registered as the `MenuSfx` autoload.
- **Done:** `tests/audio/test_ui_sounds.gd` checks each call plays its own
  pool, a missing pool is quiet, and sounds play while the tree is paused.

### 22.2 MenuSound component ✅
- `scripts/ui/menu_sound.gd`: plays move, select and back for one menu
  through `UiSounds`.
- **Done:** its contract is agreed and `tests/ui/test_menu_sound.gd` checks
  it.

### 22.3 went_back on TitleMenu and PauseMenu ✅
- Each emits `went_back` when cancel, pad B or Back closes a page or
  unpauses. Their contracts in `17_game_feel.md` and `16_pre_juice_polish.md`
  gain the signal.
- **Done:** `test_title_menu.gd` and `test_pause_menu.gd` check it is
  emitted exactly when a page closes, and not when cancel changes nothing.

### 22.4 Wire the menus ✅
- A `MenuSound` in `title_menu.tscn`, `pause_menu.tscn` and
  `shop_overlay.tscn`, with each menu's `went_back` connected to it.
- **Done:** the smoke run passes and the menus play their sounds in game.

## Performance evaluation
The load measured, the budget, and each option weighed:

| Option | Before (ms) | After (ms) | Flexibility cost | Decision |
| ------ | ----------- | ---------- | ---------------- | -------- |

Skipped by the user on 2026-12-04 as unnecessary. Each frame the `MenuSfx`
autoload advances the voice timers of three `SoundPool`s, and each menu's
`MenuSound` does one type check per node added to the tree (bodies streamed
in by the generator included). Sounds only start on input, and mixing runs
on the audio thread, outside the frame budget.
