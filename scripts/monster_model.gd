extends Node3D
## Bestiary visual: instances one CC0 monster, scales it to a fixed world height
## and exposes the same play()/ap/stepper surface the knight actor used, so
## enemy.gd does not care which creature it is driving.

const STEP_FPS := 15.0

var ap: AnimationPlayer = null
var stepper: Node = null
var model: Node3D = null
var _clips := {}          ## lower-case animation name -> real name
var _current := ""
var _base_y := 0.0
var _body_h := 1.0
var _t := 0.0

func build_from(path: String, height: float, tint := Color.WHITE) -> void:
	var ps: PackedScene = load(path)
	if ps == null:
		return
	model = ps.instantiate()
	add_child(model)
	var box := _bounds(model)
	var s := _fit_scale(box.size)
	model.scale = Vector3.ONE * s
	# drop the model so its lowest point sits on the ground
	model.position.y = -box.position.y * s
	_base_y = model.position.y
	_body_h = height
	call_deferred("_fix_scale")

	ap = model.find_child("AnimationPlayer", true, false)
	if ap != null:
		for a in ap.get_animation_list():
			var key := String(a).to_lower()
			if not _clips.has(key):
				_clips[key] = a
		stepper = Node.new()
		stepper.set_script(preload("res://scripts/stepped_anim.gd"))
		add_child(stepper)
		stepper.setup(ap, STEP_FPS)
	if tint != Color.WHITE:
		for m in model.find_children("*", "MeshInstance3D", true, false):
			var src: Material = (m as MeshInstance3D).get_active_material(0)
			var mat: StandardMaterial3D
			if src is StandardMaterial3D:
				mat = (src as StandardMaterial3D).duplicate()
			else:
				mat = StandardMaterial3D.new()
			mat.albedo_color = tint
			(m as MeshInstance3D).material_override = mat
	play("HumanArmature|Idle")

## Height alone is not enough: a cobra is 25 units long and 0.6 tall, so
## fitting it by height alone would make a 46 m snake. Allow a creature to be
## up to four times longer than it is tall, and let whichever limit is tighter
## win, so a wide swamp blob is not shrunk into a puddle.
func _fit_scale(size: Vector3) -> float:
	var by_height := _body_h / maxf(size.y, 0.001)
	var longest := maxf(size.x, size.z)
	var by_length := (_body_h * 4.0) / maxf(longest, 0.001)
	return minf(by_height, by_length)

func _bounds(n: Node3D) -> AABB:
	var merged := AABB()
	var first := true
	for m in n.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		if mi.mesh == null:
			continue
		var ab := mi.get_aabb()
		var rel := mi.transform
		var up := mi.get_parent()
		while up != null and up != n:
			rel = up.transform * rel
			up = up.get_parent()
		ab = rel * ab
		if first:
			merged = ab
			first = false
		else:
			merged = merged.merge(ab)
	return merged

## Canonical names the game logic asks for, each with the clips it prefers in
## order. KayKit's skeleton pack (95 clips) is the reference: Walking_A and
## Dodge_Forward exist, so guessing by substring sent a walk to Running_A and a
## dodge roll to a jump chop.
const ALIASES := {
	"idle": ["idle"],
	"walk": ["walking_a", "walking_b", "walking", "walk_a", "walk"],
	"run": ["running_a", "running", "run"],
	"attack": ["1h_melee_attack_chop", "melee_attack_chop", "attack_chop", "attack"],
	"attack_alt": ["1h_melee_attack_slice_diagonal", "1h_melee_attack_slice_horizontal",
		"1h_melee_attack_chop", "attack"],
	"attack_thrust": ["1h_melee_attack_stab", "1h_melee_attack_chop", "attack"],
	"heavy": ["2h_melee_attack_chop", "2h_melee_attack_slice", "1h_melee_attack_chop", "attack"],
	"hurt": ["hit_a", "hit_b", "hit"],
	"dodge": ["dodge_forward", "dodge_backward", "roll", "jump"],
	"death": ["death_a", "death_b", "dying", "death", "die"],
	"spawn": ["skeletons_awaken_floor", "awaken", "spawn"],
	"cast": ["spellcast_long", "spellcast", "1h_ranged_shoot"],
}

## Maps a canonical name (idle, walk, run, attack, hurt, dodge, death, spawn)
## onto whatever the loaded creature actually ships.
func play(clip: String, blend := 0.2, speed := 1.0, restart := false) -> void:
	if ap == null:
		return
	var pick := _resolve(clip.split("|")[-1].to_lower())
	if pick == "":
		return
	if pick == _current and not restart:
		return
	_current = pick
	ap.play(pick, blend, speed)
	if restart:
		ap.seek(0.0, true)
	if stepper != null:
		stepper.kick()

## Does this creature ship a usable clip for the given canonical name?
func has_clip(clip: String) -> bool:
	return _resolve(clip) != ""

func _resolve(want: String) -> String:
	if ALIASES.has(want):
		for k: String in ALIASES[want]:
			if _clips.has(k):
				return _clips[k]
		for k: String in ALIASES[want]:
			var loose := _find([k])
			if loose != "":
				return loose
	if _clips.has(want):
		return _clips[want]
	# Any other rig: fall back to the old substring hunt, in a safe order so a
	# "walk" request can never land on a running or jumping clip first.
	if want.contains("attack") or want.contains("bite"):
		return _find(["melee_attack", "attack", "bite", "punch"])
	if want.contains("death"):
		return _find(["dying", "death", "die"])
	if want.contains("hurt") or want.contains("stagger"):
		return _find(["hit_a", "hit"])
	if want.contains("roll") or want.contains("dodge"):
		return _find(["dodge", "roll"])
	if want.contains("walk"):
		return _find(["walking", "walk"])
	if want.contains("run"):
		return _find(["running", "run"])
	return _find(["idle", "stand"])

## Correct the scaling from the real placed transforms. A few packs nest the
## mesh under a scaled parent, which the offline AABB walk cannot see; doing it
## once in the tree guarantees the creature is exactly the height asked for and
## standing on the ground.
func _fix_scale() -> void:
	if model == null or not is_inside_tree():
		return
	# Iterate: a few packs nest the mesh under a scaled armature, so the first
	# correction can overshoot. Measuring again makes it converge exactly.
	for i in 3:
		model.force_update_transform()
		var low := INF
		var high := -INF
		var size := Vector3.ZERO
		for m in model.find_children("*", "MeshInstance3D", true, false):
			var mi := m as MeshInstance3D
			if mi.mesh == null:
				continue
			var ab: AABB = mi.global_transform * mi.get_aabb()
			low = minf(low, ab.position.y)
			high = maxf(high, ab.position.y + ab.size.y)
			size = size.max(ab.size.abs())
		if high - low <= 0.02:
			return
		var k := _fit_scale(size)
		var settled := absf(k - 1.0) < 0.02 and absf(low - global_position.y) < 0.04
		model.scale = model.scale * k
		model.position.y = -(low - global_position.y) * k
		if settled:
			break
	model.force_update_transform()
	_base_y = model.position.y

## Models that ship without clips still move: a slow breathing bob keeps a
## statue from reading as a bug, and it costs one sine per frame.
func _process(delta: float) -> void:
	if ap != null and ap.is_playing() and _current != "":
		return
	if model == null:
		return
	_t += delta
	model.position.y = _base_y + sin(_t * 2.4) * _body_h * 0.022
	model.rotation.x = sin(_t * 1.3) * 0.035

func _find(keys: Array) -> String:
	for k: String in keys:
		for name: String in _clips:
			if name.contains(k):
				return _clips[name]
	return ""
