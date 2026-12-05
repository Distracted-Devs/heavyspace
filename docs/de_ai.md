# De-AI checklist
Everything on screen that needs remaking by hand. Started 2026-12-04.

Kept as they are: thrust smoke, ship explosion, movement effects (bank,
bounce, crash bounce, camera shake), planets, sun, sky, ship model, fonts and
input icons.

## Shared UI look (do this first)
- [x] `resources/ui/holo_theme.tres`: glass panels and the cyan, gold and
  magenta text styles
- [x] Holo and arcade scanline shaders
  (`resources/shaders/holo_scanlines.gdshader`,
  `resources/shaders/arcade_scanlines.gdshader`)

## Menus and screens
- [x] **Title screen**: logo (`resources/ui/title_logo.png`), layout and
  framing, title menu (`scenes/ui/title_menu.tscn`)
- [x] **Pause menu** (`scenes/ui/pause_menu.tscn`) and the options list
  (`scenes/ui/options_list.tscn`)
- [x] **Controls view**: keyboard and controller diagrams
  (`resources/input_textures/*.svg`) and where their labels sit
- [x] **Lose screen** (`scenes/ui/lose_overlay.tscn`)
- [x] **Shop / skill tree**: overlay, skill node tiles, how the tree is
  drawn, and the shop guide (buy tag, buy hint, warp arrow)
- [x] **Tutorial overlay** (`scenes/ui/tutorial_overlay.tscn`)
- [x] **Warp prompt** (`scenes/ui/warp_prompt.tscn`)

## HUD
- [ ] **Fuel gauge**, including the "LOW FUEL" flash
- [ ] **Cargo gauge**
- [ ] **Minimap** and its grid shader
- [ ] **Target marker**
- [ ] **Mass text**: the floating numbers
- [ ] **Path predictor**: the trajectory line
- [ ] **Orbit lines**

## Visual effects
- [ ] **Warp in and out**
- [ ] **Speed lines**
- [ ] **Space dust**
- [ ] **Radial blur**
- [ ] **Pickups**: absorb and squash, grow-in, pulse

## Outside the game window
- [ ] **App icon**: `icon.svg` is still the default Godot icon
- [ ] **Text**: menu wording, tutorial lines, and skill names and
  descriptions (`resources/progression/skill_tree.tres`,
  `resources/progression/effects/*.tres`)

# Notes
Colours:
- 0093d6 blue
- b8c962 green 
- b022c3 purple 
