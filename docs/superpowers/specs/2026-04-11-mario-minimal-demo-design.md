# Minimal Mario-like Demo — Design

**Date:** 2026-04-11
**Engine:** Godot 4.6 (stable)
**Language:** GDScript

## Goal

A playable one-level 2D platformer in the style of Super Mario Bros. The
player runs, jumps, stomps enemies, collects coins, and reaches a goal flag
to win. Dying (enemy contact or falling into a pit) reloads the level.

## Scope (what's in)

- One horizontal level (~30–40 tiles wide)
- Player: run, jump, gravity, death, respawn
- One enemy type: goomba (walks, flips at edges/walls, stompable, deadly on side contact)
- Collectible coins with counter
- Goal flag that triggers a "You Win" state
- Simple HUD with coin count and win/lose message
- Generated 16×16 pixel art sprites (no external assets)
- Keyboard controls: Arrow keys + WASD + Space (jump)

## Scope (what's out — YAGNI)

- No power-ups (mushroom/fire flower)
- No multiple levels or world map
- No save system / lives / score beyond coin count
- No audio
- No title screen or menus beyond win/lose text
- No controller / touch input

## Architecture

Standard Godot scene-per-entity pattern:

- `scenes/Level1.tscn` — root level. Contains TileMap (terrain), Player instance,
  enemies, coins, goal, HUD (CanvasLayer), and a Camera2D following the player.
- `scenes/Player.tscn` — CharacterBody2D + Sprite2D + CollisionShape2D
- `scenes/Goomba.tscn` — CharacterBody2D + Sprite2D + CollisionShape2D + Area2D for stomp detection
- `scenes/Coin.tscn` — Area2D + Sprite2D + CollisionShape2D
- `scenes/Goal.tscn` — Area2D + Sprite2D + CollisionShape2D
- `scenes/HUD.tscn` — CanvasLayer + Label nodes

Scripts in `scripts/` mirror the scenes.

## Components

### Player (`player.gd`)
- CharacterBody2D. Gravity applied each physics frame.
- Horizontal input: `ui_left`/`ui_right` (mapped to Left, A, Right, D)
- Jump: `ui_accept` (Space) when `is_on_floor()`
- Death triggers: falling below y=1000, or side-collision with a goomba
- On death: emit signal, level reloads after short delay

### Goomba (`goomba.gd`)
- CharacterBody2D with constant horizontal speed
- Flips direction when hitting a wall or reaching a platform edge (raycast check)
- Top Area2D: if player enters from above, goomba dies and player gets a small bounce
- Body collision: if player touches from side/below, player dies

### Coin (`coin.gd`)
- Area2D; on `body_entered` by player, increments HUD coin count and queue_frees itself

### Goal (`goal.gd`)
- Area2D; on `body_entered` by player, HUD shows "You Win!" and level reloads after 2s

### HUD (`hud.gd`)
- Coin count label (top-left)
- Center message label (hidden unless win/lose)

### Level (`level.gd`)
- Wires HUD signals, handles player death → reload timer

## Assets

All sprites generated programmatically as 16×16 PNGs:

- `player.png` — red cap, blue overalls figure (single frame acceptable)
- `goomba.png` — brown mushroom enemy
- `coin.png` — yellow circular coin
- `tile_ground.png` — brown brick ground tile
- `tile_stone.png` — gray stone platform tile
- `flag.png` — 16×32 green pole with flag

Background: solid sky-blue ColorRect behind the TileMap.

## Input Map (project settings)

- `ui_left`: Left arrow, A
- `ui_right`: Right arrow, D
- `ui_accept`: Space (also Enter by default; kept)

## Level Layout

Horizontal level, player spawns on the left:

1. Ground strip with a small pit (death zone) around x=12
2. Raised platform of stone tiles around x=16–20
3. Two goombas: one on ground, one on platform
4. ~5 coins: 3 on ground path, 2 above the platform
5. Goal flag at far right (~x=36)

## How the user runs it

1. Open `Godot_v4.6.2-stable_win64.exe`
2. Click "Import" and select this folder (contains `project.godot`)
3. Press F5 to play, select `Level1.tscn` as main scene if prompted

## Testing approach

This is a Godot project built on a Windows host without a headless test
runner. Verification is manual: launch the editor, press F5, and confirm:
jump works, coins disappear on pickup, goomba stomp works, side contact
kills, goal shows win. No automated test suite in scope.
