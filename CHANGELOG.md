# Changelog

All notable, player-facing changes to Avalon II. Newest first.

## Unreleased — chest loot, save and bloodstain fixes

### Added
- Chests now roll a weighted reward instead of always paying 150 souls
  (`scripts/loot.gd`): a small soul pile (+120), a large pile (+340), a flask
  refill (Estus +1, capped at 5), a free upgrade (+10 max HP) or a jackpot
  (+650 souls, Estus +1, upgrade). The reward line appears as a toast when the
  chest opens.

### Fixed
- Max HP and the upgrade count were not written to the save file, so every
  upgrade bought with souls (and now chest upgrades) vanished on load.
  `scripts/save_game.gd` now stores both, and clamps the loaded HP to the
  restored maximum.
- Dying twice without reclaiming the previous pile left two soul orbs on the
  map, so souls could be recovered from both. A new death now replaces the old
  bloodstain (`scripts/game.gd` `_drop_souls`, orbs join the `soul_orbs` group).
- Lock-on stayed on a defeated knight: the camera kept strafing a corpse and
  attacks still aimed at it. The lock now drops as soon as the target leaves
  the `enemies` group (`scripts/player.gd` `_lock_target_alive`).
- Every enemy death logged `The tweened property "transparency" does not exist`
  because the death tween targeted the model's root `Node3D`. The stray tween
  was removed (`scripts/enemy.gd`).

### Checks
- Headless probes: loot table (weights sum to 100, distribution within 4
  points over 20k rolls, copy-not-mutate, all five rewards granted with the
  right stat change, Estus cap, real chest on the map pays once), save/load
  round trip (souls, max HP, upgrades), attacks/dashes with all four weapons
  (stamina inside `[0, max]`), lock-on (acquire + drop on death), pause menu
  upgrade, death → bloodstain → respawn → reclaim, no stacked bloodstains, a
  900-frame soak with quality-tier cycling, and every script parsing.
  Result: 0 failures.
