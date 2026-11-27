extends SceneTree
## Bakes the Quaternius UAL animations (Rigify "DEF-*" rig) onto the anime
## character's VRM skeleton ("J_Bip_*" rig) as one AnimationLibrary.
## Run headless: godot --headless --path . -s tools/bake_anime_anims.gd

const TARGET := "res://assets/animations/ual1.glb"
const SOURCES := ["res://assets/animations/ual2.glb"]
const OUT := "res://assets/animations/ual2_on_ual1.tres"
const FPS := 24
# Only the clips the game actually plays (plus generic locomotion variants).
const KEEP := [
	"Idle", "Walk", "Jog", "Sprint", "Roll", "Jump", "Hit", "Death",
	"Sword", "Punch", "Pistol", "Spell", "Crouch", "Interact", "PickUp",
	"OverhandThrow",
]

static func bone_map() -> Dictionary:
	var m := {
		"DEF-hips": "J_Bip_C_Hips",
		"DEF-spine.001": "J_Bip_C_Spine",
		"DEF-spine.002": "J_Bip_C_Chest",
		"DEF-spine.003": "J_Bip_C_UpperChest",
		"DEF-neck": "J_Bip_C_Neck",
		"DEF-head": "J_Bip_C_Head",
		"DEF-shoulder.L": "J_Bip_L_Shoulder",
		"DEF-upper_arm.L": "J_Bip_L_UpperArm",
		"DEF-forearm.L": "J_Bip_L_LowerArm",
		"DEF-hand.L": "J_Bip_L_Hand",
		"DEF-shoulder.R": "J_Bip_R_Shoulder",
		"DEF-upper_arm.R": "J_Bip_R_UpperArm",
		"DEF-forearm.R": "J_Bip_R_LowerArm",
		"DEF-hand.R": "J_Bip_R_Hand",
		"DEF-thigh.L": "J_Bip_L_UpperLeg",
		"DEF-shin.L": "J_Bip_L_LowerLeg",
		"DEF-foot.L": "J_Bip_L_Foot",
		"DEF-toe.L": "J_Bip_L_ToeBase",
		"DEF-thigh.R": "J_Bip_R_UpperLeg",
		"DEF-shin.R": "J_Bip_R_LowerLeg",
		"DEF-foot.R": "J_Bip_R_Foot",
		"DEF-toe.R": "J_Bip_R_ToeBase",
	}
	var fingers := {
		"f_index": "Index", "f_middle": "Middle", "f_ring": "Ring",
		"f_pinky": "Little", "thumb": "Thumb",
	}
	for side in ["L", "R"]:
		for src_f in fingers:
			for n in ["01", "02", "03"]:
				m["DEF-%s.%s.%s" % [src_f, n, side]] = "J_Bip_%s_%s%s" % [side, fingers[src_f], n.substr(1, 1)]
	return m

var tgt_skel: Skeleton3D
var skel_base := "Skeleton3D"
var rest_local: Array = []
var rest_global: Array = []
var parent_idx: Array = []
var tgt_index := {}          # DEF name -> target bone idx
var src_of: Array = []       # target bone idx -> source bone idx (-1 if unmapped)
var corr: Basis
var hip_scale := 1.0
var src_hips_rest: Transform3D

static func _find_src(sindex: Dictionary, key: String) -> int:
	if sindex.has(key):
		return sindex[key]
	var short := key.replace("DEF-", "").to_lower().replace(".", "_")
	# UE-style rig used by ual2: upper_arm.L -> upperarm_l, spine.001 -> spine_01
	var ue := short.replace("upper_arm", "upperarm").replace("lower_arm", "lowerarm")
	ue = ue.replace("spine.00", "spine_0").replace("_001", "_01").replace("_002", "_02").replace("_003", "_03")
	ue = ue.replace("hips", "pelvis").replace("clavicle", "clavicle").replace("shoulder", "clavicle")
	ue = ue.replace("shin", "calf").replace("toe", "ball")
	for k in sindex:
		var n: String = str(k).to_lower()
		for p in ["def-", "org-", "j_bip_"]:
			if n.begins_with(p):
				n = n.substr(p.length())
		if n == short or n == ue:
			return sindex[k]
	return -1

func _initialize() -> void:
	var tps: PackedScene = load(TARGET)
	if tps == null:
		print("BAKE FAIL: target model missing")
		quit()
		return
	var troot: Node3D = tps.instantiate()
	root.add_child(troot)
	tgt_skel = troot.find_child("Skeleton3D", true, false)
	if tgt_skel == null:
		print("BAKE FAIL: no skeleton in target")
		quit()
		return
	skel_base = str(troot.get_path_to(tgt_skel))
	print("SKEL_BASE=", skel_base)
	var n := tgt_skel.get_bone_count()
	rest_local.resize(n)
	rest_global.resize(n)
	parent_idx.resize(n)
	src_of.resize(n)
	src_of.fill(-1)
	for i in n:
		rest_local[i] = tgt_skel.get_bone_rest(i)
		rest_global[i] = tgt_skel.get_bone_global_rest(i)
		parent_idx[i] = tgt_skel.get_bone_parent(i)
	var map := bone_map()

	var lib := AnimationLibrary.new()
	var count := 0
	for path in SOURCES:
		var sps: PackedScene = load(path)
		var sroot: Node3D = sps.instantiate()
		root.add_child(sroot)
		var sskel: Skeleton3D = sroot.find_child("Skeleton3D", true, false)
		var sap: AnimationPlayer = sroot.find_child("AnimationPlayer", true, false)
		print("SRC ", path, " bones=", sskel.get_bone_count(), " anims=", sap.get_animation_list().size())
		# per-source rig mapping (bone lists are identical across the two packs)
		var sindex := {}
		for i in sskel.get_bone_count():
			sindex[sskel.get_bone_name(i)] = i
		for k in map:
			var t: int = tgt_skel.find_bone(map[k])
			if t < 0:
				t = tgt_skel.find_bone(k)  # target already uses the DEF- rig
			var s: int = _find_src(sindex, k)
			if t >= 0 and s >= 0:
				src_of[t] = s
				tgt_index[k] = t
		var hips_s: int = _find_src(sindex, "DEF-hips")
		if hips_s < 0:
			sroot.queue_free()
			continue
		src_hips_rest = sskel.get_bone_global_rest(hips_s)
		var tgt_hips: int = tgt_skel.find_bone("J_Bip_C_Hips")
		if tgt_hips < 0:
			tgt_hips = tgt_skel.find_bone("DEF-hips")
		corr = (rest_global[tgt_hips].basis * src_hips_rest.basis.inverse()).orthonormalized()
		hip_scale = rest_global[tgt_hips].origin.y / src_hips_rest.origin.y

		for aname in sap.get_animation_list():
			var keep := false
			for k in KEEP:
				if aname.begins_with(k):
					keep = true
					break
			if not keep:
				continue
			var src_anim: Animation = sap.get_animation(aname)
			if src_anim == null:
				continue
			var baked := _bake(sap, sskel, src_anim, aname)
			lib.add_animation(aname, baked)
			count += 1
		sroot.queue_free()

	var err := ResourceSaver.save(lib, OUT)
	print("BAKED ", count, " animations -> ", OUT, " err=", err)
	quit()
	return

func _bake(sap: AnimationPlayer, sskel: Skeleton3D, src_anim: Animation, aname: String) -> Animation:
	var dur: float = maxf(src_anim.length, 0.05)
	var frames := maxi(int(ceil(dur * FPS)), 2)
	var out := Animation.new()
	out.length = dur
	out.loop_mode = src_anim.loop_mode
	# rotation track per mapped target bone, position track for the hips
	var hips_target: int = tgt_skel.find_bone("J_Bip_C_Hips")
	if hips_target < 0:
		hips_target = tgt_skel.find_bone("DEF-hips")
	var rot_tracks := {}
	var pos_track := -1
	var hips_t := -1
	for t in src_of.size():
		if src_of[t] < 0:
			continue
		var bname := tgt_skel.get_bone_name(t)
		if t == hips_target:
			hips_t = t
		rot_tracks[t] = out.add_track(Animation.TYPE_ROTATION_3D)
		out.track_set_path(rot_tracks[t], NodePath(skel_base + ":" + bname))
		out.track_set_interpolation_type(rot_tracks[t], Animation.INTERPOLATION_LINEAR)
		if hips_t == t:
			pos_track = out.add_track(Animation.TYPE_POSITION_3D)
			out.track_set_path(pos_track, NodePath(skel_base + ":" + bname))
			out.track_set_interpolation_type(pos_track, Animation.INTERPOLATION_LINEAR)
	sap.play(aname)
	for f in frames + 1:
		var t := minf(dur, float(f) / FPS)
		sap.seek(t, true)
		_fill_frame(sskel, out, rot_tracks, pos_track, hips_t, t)
	return out

func _fill_frame(sskel: Skeleton3D, out: Animation, rot_tracks: Dictionary,
		pos_track: int, hips_t: int, time: float) -> void:
	# A pose is the bone's REST orientation times a rotation applied in its
	# parent's frame. Copying the source's absolute orientation wrecks the
	# target rig (limbs stretch and twist), so only the deltas are mapped and
	# they are re-applied on top of each target bone's own rest pose.
	for t in src_of.size():
		var s: int = src_of[t]
		if s < 0:
			continue
		var src_pose: Transform3D = sskel.get_bone_pose(s)
		var src_rest: Transform3D = sskel.get_bone_rest(s)
		var tgt_rest: Transform3D = rest_local[t]
		# What the clip does to the bone, measured in the bone's own axes...
		var delta_local: Basis = (src_rest.basis.inverse() * src_pose.basis).orthonormalized()
		# ...replayed on the target bone, on top of its own rest orientation.
		var pose_basis: Basis = (tgt_rest.basis * delta_local).orthonormalized()
		out.track_insert_key(rot_tracks[t], time, pose_basis.get_rotation_quaternion())
		if t == hips_t and pos_track >= 0:
			var src_g: Transform3D = sskel.get_bone_global_pose(s)
			var offset: Vector3 = corr * (src_g.origin - src_hips_rest.origin) * hip_scale
			out.track_insert_key(pos_track, time, tgt_rest.origin + offset)
