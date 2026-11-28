extends Node
## CC0 bestiary (88 models under assets/bestiary). Only the species the dungeon
## actually spawns are listed here; each one carries its own scale, stats and
## one-line flavour so a spawn point only needs a name.

const DIR := "res://assets/bestiary/"

## height is the world height in metres the model is scaled to, so a 55 m forest
## monster and a 30 cm rat both stand on the floor at the size the game expects.
const SPECIES := {
	"wolf": {"file": "wolf-1__wolf.glb", "height": 1.15, "hp": 70.0, "dmg": 12.0, "speed": 4.2},
	"fox": {"file": "5-low-poly-animals__red-fox.glb", "height": 0.95, "hp": 55.0, "dmg": 10.0, "speed": 4.6},
	"tiger": {"file": "tiger__tiger.glb", "height": 1.55, "hp": 105.0, "dmg": 18.0, "speed": 4.4},
	"bear": {"file": "white-bear-low-poly__bear.glb", "height": 1.95, "hp": 150.0, "dmg": 22.0, "speed": 3.4},
	"boar": {"file": "porco__porco.glb", "height": 1.15, "hp": 80.0, "dmg": 14.0, "speed": 4.8},
	"auroch": {"file": "auroch-male-and-female__auroch_bull.glb", "height": 1.85, "hp": 165.0, "dmg": 24.0, "speed": 3.2},
	"rhino": {"file": "white-rhinoceros__white_rhino.glb", "height": 2.05, "hp": 200.0, "dmg": 26.0, "speed": 3.6},
	"hippo": {"file": "hippo__hippo.glb", "height": 1.75, "hp": 180.0, "dmg": 24.0, "speed": 2.9},
	"gorilla": {"file": "gorilla-male__gorilla_male.glb", "height": 1.85, "hp": 175.0, "dmg": 25.0, "speed": 3.3},
	"croc": {"file": "crocodile__croc2.glb", "height": 1.05, "hp": 130.0, "dmg": 20.0, "speed": 3.1},
	"cobra": {"file": "cobra-0__cobra.glb", "height": 1.1, "hp": 60.0, "dmg": 16.0, "speed": 4.0},
	"spider": {"file": "pixispider__pixispider.glb", "height": 1.15, "hp": 65.0, "dmg": 13.0, "speed": 4.7},
	"slime": {"file": "fbx-blend-lowpoly-animated-slime__slime.glb", "height": 0.85, "hp": 45.0, "dmg": 8.0, "speed": 2.6},
	"limule": {"file": "swamp-limule__limule-final.glb", "height": 1.5, "hp": 120.0, "dmg": 17.0, "speed": 3.0},
	"rat": {"file": "rat-pack__rat.glb", "height": 0.75, "hp": 40.0, "dmg": 7.0, "speed": 5.0},
	"bat": {"file": "textured-cute-monster-pack__bat.glb", "height": 0.9, "hp": 50.0, "dmg": 9.0, "speed": 5.2},
	"hornet": {"file": "3d-hornetwasp__hornet.glb", "height": 0.8, "hp": 45.0, "dmg": 8.0, "speed": 5.4},
	"crab": {"file": "textured-cute-monster-pack__crab.glb", "height": 0.85, "hp": 90.0, "dmg": 12.0, "speed": 2.8},
	"raven": {"file": "raven-0__raven_0.glb", "height": 0.7, "hp": 35.0, "dmg": 6.0, "speed": 5.6},
	"cactus": {"file": "textured-cute-monster-pack__cactus.glb", "height": 1.7, "hp": 110.0, "dmg": 15.0, "speed": 2.4},
	"alien": {"file": "textured-cute-monster-pack__alien.glb", "height": 2.0, "hp": 160.0, "dmg": 21.0, "speed": 3.8},
	"cyclops": {"file": "textured-cute-monster-pack__cyclops.glb", "height": 3.0, "hp": 260.0, "dmg": 30.0, "speed": 2.7},
	"cthulhu": {"file": "textured-cute-monster-pack__cthulhu.glb", "height": 3.2, "hp": 280.0, "dmg": 32.0, "speed": 2.5},
	"dragon": {"file": "cethiels-dragon-3d__dragon.glb", "height": 3.6, "hp": 320.0, "dmg": 34.0, "speed": 3.4},
	"forest": {"file": "forest-monster__forest-monster-final.glb", "height": 4.4, "hp": 360.0, "dmg": 36.0, "speed": 2.3},
	"earthdragon": {"file": "earth-dragon-lowpoly__earthdragon.glb", "height": 4.0, "hp": 400.0, "dmg": 38.0, "speed": 2.2},
	# KayKit skeletons (CC0): the training maze garrison. Their own folder, so
	# each entry carries a "dir" the model loader honours.
	"skeleton": {"file": "Skeleton_Warrior.glb", "dir": "res://assets/skeletons/", "height": 2.0, "hp": 90.0, "dmg": 15.0, "speed": 3.4},
	"minion": {"file": "Skeleton_Minion.glb", "dir": "res://assets/skeletons/", "height": 1.55, "hp": 60.0, "dmg": 11.0, "speed": 3.9},
	"lich": {"file": "Skeleton_Mage.glb", "dir": "res://assets/skeletons/", "height": 2.1, "hp": 150.0, "dmg": 20.0, "speed": 2.8},
}

## Every file in the folder, so the count is checkable against what shipped.
static func all_files() -> Array:
	var out: Array = []
	var d := DirAccess.open(DIR)
	if d == null:
		return out
	for f in d.get_files():
		if f.ends_with(".glb"):
			out.append(f)
	return out

static func has(kind: String) -> bool:
	return SPECIES.has(kind)

static func stats(kind: String) -> Dictionary:
	return SPECIES.get(kind, SPECIES["wolf"])
