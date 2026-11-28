class_name Layers
## Collision layer matrix (project.godot [layer_names]). Masks stay as small
## numbers on purpose: every body only ever tests the two or three layers it
## needs, and visual effects never touch actors or the player's weapon.
##
##   world  — floors, walls, props with colliders
##   player — the player body
##   actor  — enemies and the boss
##   fx     — arrows, spells, debris: collide with the world only

const WORLD := 1
const PLAYER := 2
const ACTOR := 4
const FX := 8
