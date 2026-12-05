extends Node
## Hand-authored weapon clips for poses the CC0 libraries do not ship: pistol
## raise/fire (recoil) and spell charge/release.
##
## These are real rotation keys on the mannequin's own bones (the DEF- spine and
## arm chain), installed into the AnimationPlayer at load time, so they blend
## with the licensed locomotion clips instead of fighting them.

const RIG := "Rig/Skeleton3D:"
const SPINE2 := "DEF-spine.002"
const SPINE3 := "DEF-spine.003"
const ARM_L := "DEF-upper_arm.L"
const ARM_R := "DEF-upper_arm.R"
const FOREARM_L := "DEF-forearm.L"
const FOREARM_R := "DEF-forearm.R"
const HAND_R := "DEF-hand.R"
const HEAD := "DEF-head"

## name: {length, bones: {bone: [[time, Vector3 degrees], ...]}}
const CLIPS := {
	"Pistol_Raise": {
		"length": 0.22,
		"bones": {
			SPINE3: [[0.0, Vector3(0, 0, 0)], [0.14, Vector3(-3, -6, 0)], [0.22, Vector3(-4, -8, 0)]],
			ARM_R: [[0.0, Vector3(0, 0, 0)], [0.22, Vector3(-64, 8, 92)]],
			FOREARM_R: [[0.0, Vector3(0, 0, 0)], [0.22, Vector3(0, 6, 0)]],
			HAND_R: [[0.0, Vector3(0, 0, 0)], [0.22, Vector3(0, 0, -6)]],
			HEAD: [[0.0, Vector3(0, 0, 0)], [0.22, Vector3(0, -6, 0)]],
		},
	},
	"Pistol_Fire": {
		"length": 0.34,
		"bones": {
			SPINE2: [[0.0, Vector3(0, 0, 0)], [0.09, Vector3(-6, 0, 0)], [0.34, Vector3(0, 0, 0)]],
			SPINE3: [[0.0, Vector3(-4, -8, 0)], [0.09, Vector3(6, -10, 0)], [0.2, Vector3(-2, -7, 0)], [0.34, Vector3(0, 0, 0)]],
			ARM_R: [[0.0, Vector3(-64, 8, 92)], [0.06, Vector3(-46, 8, 104)], [0.16, Vector3(-70, 8, 88)], [0.34, Vector3(0, 0, 0)]],
			FOREARM_R: [[0.0, Vector3(0, 6, 0)], [0.06, Vector3(0, -10, 0)], [0.2, Vector3(0, 4, 0)], [0.34, Vector3(0, 0, 0)]],
			HAND_R: [[0.0, Vector3(0, 0, -6)], [0.06, Vector3(-14, 0, -6)], [0.2, Vector3(0, 0, -4)], [0.34, Vector3(0, 0, 0)]],
			HEAD: [[0.0, Vector3(0, -6, 0)], [0.09, Vector3(-4, -8, 0)], [0.34, Vector3(0, 0, 0)]],
		},
	},
	"Cast_Charge": {
		"length": 0.60,
		"bones": {
			SPINE2: [[0.0, Vector3(0, 0, 0)], [0.3, Vector3(6, 0, 0)], [0.6, Vector3(8, 0, 0)]],
			SPINE3: [[0.0, Vector3(0, 0, 0)], [0.3, Vector3(-10, 0, 0)], [0.6, Vector3(-12, 0, 0)]],
			ARM_R: [[0.0, Vector3(0, 0, 0)], [0.35, Vector3(-20, 10, 96)], [0.6, Vector3(-22, 12, 104)]],
			FOREARM_R: [[0.0, Vector3(0, 0, 0)], [0.35, Vector3(0, 34, 0)], [0.6, Vector3(0, 40, 0)]],
			HAND_R: [[0.0, Vector3(0, 0, 0)], [0.35, Vector3(0, 0, -14)], [0.6, Vector3(0, 0, -18)]],
			HEAD: [[0.0, Vector3(0, 0, 0)], [0.45, Vector3(-10, 0, 0)], [0.6, Vector3(-12, 0, 0)]],
		},
	},
	"Cast_Release": {
		"length": 0.34,
		"bones": {
			SPINE2: [[0.0, Vector3(8, 0, 0)], [0.1, Vector3(-10, 0, 0)], [0.34, Vector3(0, 0, 0)]],
			SPINE3: [[0.0, Vector3(-12, 0, 0)], [0.1, Vector3(8, 0, 0)], [0.34, Vector3(0, 0, 0)]],
			ARM_R: [[0.0, Vector3(-22, 12, 104)], [0.1, Vector3(0, -8, 16)], [0.34, Vector3(0, 0, 0)]],
			FOREARM_R: [[0.0, Vector3(0, 40, 0)], [0.1, Vector3(0, 2, 0)], [0.34, Vector3(0, 0, 0)]],
			HAND_R: [[0.0, Vector3(0, 0, -18)], [0.1, Vector3(0, 0, 10)], [0.34, Vector3(0, 0, 0)]],
		},
	},
	## Estus: the flask comes up in the left hand, the head tips back for the
	## gulp, then the arm drops. The heal lands at the gulp (~0.55 s), so a hit
	## that arrives during the raise takes the charge away with nothing back.
	"Drink": {
		"length": 1.15,
		"bones": {
			SPINE2: [[0.0, Vector3(0, 0, 0)], [0.5, Vector3(-3, 0, 0)], [0.8, Vector3(-2, 0, 0)], [1.15, Vector3(0, 0, 0)]],
			SPINE3: [[0.0, Vector3(0, 0, 0)], [0.5, Vector3(-4, 6, 0)], [0.85, Vector3(-3, 6, 0)], [1.15, Vector3(0, 0, 0)]],
			ARM_R: [[0.0, Vector3(0, 0, 0)], [0.5, Vector3(10, -12, 6)], [1.15, Vector3(0, 0, 0)]],
			FOREARM_R: [[0.0, Vector3(0, 0, 0)], [0.5, Vector3(0, 20, 0)], [1.15, Vector3(0, 0, 0)]],
			ARM_L: [[0.0, Vector3(0, 0, 0)], [0.32, Vector3(-18, 24, -30)], [0.55, Vector3(-52, 40, -54)], [0.85, Vector3(-50, 40, -52)], [1.15, Vector3(0, 0, 0)]],
			FOREARM_L: [[0.0, Vector3(0, 0, 0)], [0.32, Vector3(0, -40, 0)], [0.55, Vector3(0, -104, 0)], [0.85, Vector3(0, -100, 0)], [1.15, Vector3(0, 0, 0)]],
			HEAD: [[0.0, Vector3(0, 0, 0)], [0.32, Vector3(-6, 0, 0)], [0.55, Vector3(-22, 0, 0)], [0.85, Vector3(-20, 0, 0)], [1.15, Vector3(0, 0, 0)]],
		},
	},
	## Held guard: the blade is up across the chest and the player breathes
	## behind it. Loops, so the stance stays up for as long as C is held.
	"Guard": {
		"length": 1.2,
		"loop": true,
		"bones": {
			SPINE2: [[0.0, Vector3(2, 0, 0)], [0.6, Vector3(4, 0, 0)], [1.2, Vector3(2, 0, 0)]],
			SPINE3: [[0.0, Vector3(-3, -10, 0)], [0.6, Vector3(-4, -10, 0)], [1.2, Vector3(-3, -10, 0)]],
			ARM_R: [[0.0, Vector3(-38, -14, 74)], [0.6, Vector3(-35, -14, 72)], [1.2, Vector3(-38, -14, 74)]],
			FOREARM_R: [[0.0, Vector3(0, 58, 0)], [0.6, Vector3(0, 55, 0)], [1.2, Vector3(0, 58, 0)]],
			HAND_R: [[0.0, Vector3(0, 0, -12)], [0.6, Vector3(0, 0, -12)], [1.2, Vector3(0, 0, -12)]],
			ARM_L: [[0.0, Vector3(16, 18, -34)], [0.6, Vector3(14, 18, -32)], [1.2, Vector3(16, 18, -34)]],
			FOREARM_L: [[0.0, Vector3(0, -54, 0)], [0.6, Vector3(0, -52, 0)], [1.2, Vector3(0, -54, 0)]],
			HEAD: [[0.0, Vector3(-4, 0, 0)], [0.6, Vector3(-3, 0, 0)], [1.2, Vector3(-4, 0, 0)]],
		},
	},
}

## Installs the clips on the player's AnimationPlayer. Returns how many landed.
static func install(anim: AnimationPlayer) -> int:
	if anim == null:
		return 0
	var lib := anim.get_animation_library("")
	if lib == null:
		lib = AnimationLibrary.new()
		anim.add_animation_library("", lib)
	var made := 0
	for clip_name: String in CLIPS:
		if lib.has_animation(clip_name):
			continue
		lib.add_animation(clip_name, build(String(clip_name)))
		made += 1
	return made

static func build(clip_name: String) -> Animation:
	var spec: Dictionary = CLIPS[clip_name]
	var a := Animation.new()
	a.length = float(spec["length"])
	a.loop_mode = Animation.LOOP_LINEAR if bool(spec.get("loop", false)) else Animation.LOOP_NONE
	a.step = 0.02
	var bones: Dictionary = spec["bones"]
	for bone: String in bones:
		var keys: Array = bones[bone]
		var t := a.add_track(Animation.TYPE_ROTATION_3D)
		a.track_set_path(t, RIG + bone)
		a.track_set_interpolation_type(t, Animation.INTERPOLATION_LINEAR)
		for k: Array in keys:
			var e: Vector3 = k[1]
			var q := Quaternion.from_euler(Vector3(deg_to_rad(e.x), deg_to_rad(e.y), deg_to_rad(e.z)))
			a.rotation_track_insert_key(t, float(k[0]), q)
	return a

static func names() -> Array:
	return CLIPS.keys()
