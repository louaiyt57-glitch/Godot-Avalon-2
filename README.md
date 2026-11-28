# AVALON II

Sequel to AVALON, built with Godot 4 (3D, mobile renderer).

## Structure
- `scenes/` — Godot scenes
- `scripts/` — GDScript

## Getting started
Open the folder in Godot 4.3+ and press Play.

## Controls
- **WASD** — move, **Shift** — sprint, **Space** — dodge roll (i-frames)
- **Mouse** — camera, **LMB** — light attack, **RMB** — heavy attack
- **1 / 2 / 3 / 4** — Sword / Spear / Bow / Sorcery
- **Q** — lock-on, **F** — drink Estus, **R** — restart after death

## On a phone
The whole UI is touch: left thumb-stick to move, buttons for attack, heavy,
dodge, weapon switch (WPN), bow, sorcery, Estus, lock-on and the pause menu.
Pause menu: quality tier, frame cap, volume, save, load, upgrade
(200 souls → +10 max HP).

## Chests
A chest rolls one reward from `scripts/loot.gd`: souls (small or large), an
Estus refill, a free upgrade, or the rare jackpot. The reward is shown as a
toast. Max HP, upgrades and souls survive save/load.

## Checks
The game has no unit-test framework; behaviour is checked headless with
throwaway probe scripts (`godot --headless --path . --script probe.gd`) that
boot `scenes/main.tscn`, drive the player and quit non-zero on failure.


