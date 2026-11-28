extends Node
## Hand-authored weapon clips for poses the CC0 libraries do not ship: bow
## draw/release, spear thrust/sweep and spell charge/release.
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
	"Bow_Draw": {
		"length": 0.55,
		"bones": {
			SPINE3: [[0.0, Vector3(0, 0, 0)], [0.3, Vector3(-4, -14, 0)], [0.55, Vector3(-6, -16, 0)]],
			ARM_L: [[0.0, Vector3(0, 0, 0)], [0.28, Vector3(-6, -70, -8)], [0.55, Vector3(-8, -74, -8)]],
			FOREARM_L: [[0.0, Vector3(0, 0, 0)], [0.28, Vector3(0, -18, 0)], [0.55, Vector3(0, -20, 0)]],
			ARM_R: [[0.0, Vector3(0, 0, 0)], [0.3, Vector3(10, 34, 18)], [0.55, Vector3(12, 44, 22)]],
			FOREARM_R: [[0.0, Vector3(0, 0, 0)], [0.3, Vector3(0, 84, 0)], [0.55, Vector3(0, 96, 0)]],
			HEAD: [[0.0, Vector3(0, 0, 0)], [0.4, Vector3(0, -10, 0)], [0.55, Vector3(0, -12, 0)]],
		},
	},
	"Bow_Release": {
		"length": 0.30,
		"bones": {
			SPINE3: [[0.0, Vector3(-6, -16, 0)], [0.1, Vector3(-10, -8, 0)], [0.3, Vector3(0, 0, 0)]],
			ARM_L: [[0.0, Vector3(-8, -74, -8)], [0.1, Vector3(-10, -80, -6)], [0.3, Vector3(0, 0, 0)]],
			ARM_R: [[0.0, Vector3(12, 44, 22)], [0.08, Vector3(6, 62, 30)], [0.3, Vector3(0, 0, 0)]],
			FOREARM_R: [[0.0, Vector3(0, 96, 0)], [0.08, Vector3(0, 12, 0)], [0.3, Vector3(0, 0, 0)]],
		},
	},
	"Spear_Thrust_A": {
		"length": 0.42,
		"bones": {
			SPINE2: [[0.0, Vector3(0, 0, 0)], [0.14, Vector3(0, 18, 0)], [0.24, Vector3(0, -20, 0)], [0.42, Vector3(0, 0, 0)]],
			SPINE3: [[0.0, Vector3(0, 0, 0)], [0.14, Vector3(4, 16, 0)], [0.24, Vector3(-8, -14, 0)], [0.42, Vector3(0, 0, 0)]],
			ARM_R: [[0.0, Vector3(0, 0, 0)], [0.14, Vector3(0, 40, 40)], [0.24, Vector3(0, -20, 78)], [0.42, Vector3(0, 0, 0)]],
			FOREARM_R: [[0.0, Vector3(0, 0, 0)], [0.14, Vector3(0, 72, 0)], [0.24, Vector3(0, 6, 0)], [0.42, Vector3(0, 0, 0)]],
			ARM_L: [[0.0, Vector3(0, 0, 0)], [0.14, Vector3(0, -34, -20)], [0.24, Vector3(0, -46, -14)], [0.42, Vector3(0, 0, 0)]],
			HAND_R: [[0.0, Vector3(0, 0, 0)], [0.24, Vector3(0, 0, -18)], [0.42, Vector3(0, 0, 0)]],
		},
	},
	"Spear_Sweep": {
		"length": 0.55,
		"bones": {
			SPINE2: [[0.0, Vector3(0, 0, 0)], [0.18, Vector3(0, 34, 0)], [0.4, Vector3(0, -34, 0)], [0.55, Vector3(0, 0, 0)]],
			SPINE3: [[0.0, Vector3(0, 0, 0)], [0.18, Vector3(-6, 26, 0)], [0.4, Vector3(6, -26, 0)], [0.55, Vector3(0, 0, 0)]],
			ARM_R: [[0.0, Vector3(0, 0, 0)], [0.18, Vector3(0, 46, 54)], [0.4, Vector3(0, -38, 40)], [0.55, Vector3(0, 0, 0)]],
			FOREARM_R: [[0.0, Vector3(0, 0, 0)], [0.18, Vector3(0, 44, 0)], [0.4, Vector3(0, 20, 0)], [0.55, Vector3(0, 0, 0)]],
			ARM_L: [[0.0, Vector3(0, 0, 0)], [0.18, Vector3(0, -30, -26)], [0.4, Vector3(0, -8, -30)], [0.55, Vector3(0, 0, 0)]],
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
	a.loop_mode = Animation.LOOP_NONE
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
