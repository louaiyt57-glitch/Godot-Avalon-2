extends CharacterBody3D
## AVALON II player: third-person souls-like controller with 4 weapon paths.

signal died

const WALK_SPEED := 4.4
const SPRINT_SPEED := 7.4
const ACCEL_GROUND := 16.0
const ACCEL_AIR := 4.0
const GRAVITY := 22.0
const FALL_GRAVITY_MULT := 1.6
const TERMINAL_FALL := 45.0
const ROLL_SPEED := 9.5

const ROLL_COST := 11.0
const LIGHT_COST := 5.0
const HEAVY_COST := 13.0
const SPRINT_DRAIN := 0.0
const BOW_FOCUS := 15.0
const BOW_STAMINA := 2.0
const CAST_FOCUS := 20.0
const CAST_STAMINA := 4.0
const HITSTOP_LIGHT := 0.05
const HITSTOP_HEAVY := 0.08

# Guard: hold the blade across the body. A hit that lands on the front costs
# stamina and bleeds through at a quarter; run out of stamina and the guard
# breaks, the blow lands whole and the arms are down for over a second.
const GUARD_SCALE := 0.25
const GUARD_STAMINA_PER_DMG := 1.7
const GUARD_ARC_DOT := 0.15
const GUARD_MIN_STAMINA := 4.0
const GUARD_MOVE_SCALE := 0.5
const GUARD_BREAK_TIME := 1.1

# Parry: a fresh raise of the guard is a parry window, not a held block. A blow
# that lands inside it is turned aside whole and leaves the attacker reeling;
# a parry that meets nothing locks the parry out for a beat, so mashing the
# button is not free.
const PARRY_WINDOW := 0.26
const PARRY_MISS_LOCK := 0.7
const PARRY_STAMINA := 6.0

# Bleed: fangs and rusted steel open a wound that keeps building instead of
# hurting at once. The crimson bar under health fills cut by cut; a guard turns
# half the buildup aside but never all of it. When the bar fills, the wound
# tears open for a share of max health, then the bar closes and the grace keeps
# a second burst from chaining straight onto the first.
const BLEED_MAX := 100.0
const BLEED_HOLD := 2.6      # seconds before the wound stops being reopened
const BLEED_DECAY := 18.0    # bar lost per second once it starts closing
const BLEED_BURST := 0.10    # share of max health torn open at a full bar
const BLEED_LOCK := 1.2      # grace after a burst before it can build again
const BLEED_BLOCKED := 0.55  # buildup that survives a guard

# Estus: the flask comes up in the left hand and the heal lands at the gulp,
# not on the button press. The charge is spent the moment the hand moves, so a
# blow that lands mid-drink cancels the whole swallow.
const DRINK_TIME := 1.15
const DRINK_GULP_FROM := 0.55  # seconds after the raise starts
const DRINK_MOVE_SCALE := 0.35

const WEAPON_NAMES := ["SWORD", "PISTOL", "SORCERY"]
## Weapon art: a focus-paid flourish that differs per weapon — the sword spins
## a full crescent around the body, the pistol fans three bolts, sorcery lets
## go a ring of fire. One shared cooldown so it never becomes a spam button.
const ART_COST := 30.0
const ART_COOLDOWN := 1.2
const ART_SWEEP_TIME := 0.62
const ART_SWEEP_ARM := 0.24
const ART_NAMES := ["CRESCENT", "FAN", "NOVA"]
const WeaponAnims := preload("res://scripts/weapon_anims.gd")
const Talismans := preload("res://scripts/talismans.gd")

var max_hp := 120.0
var hp := max_hp
## Hollowing: HP the curse has taken from the cap; the bonfire prayer buys it back.
var hollow_cut := 0.0
## Character sheet from scripts/stats.gd; null keeps the old fixed values so the
## player still runs in standalone probes.
var stats: RefCounted = null
var sheet := {}
## Flat bonus from chest upgrades, kept outside the sheet so a respec can never
## take back what a treasure gave.
var bonus_hp := 0.0

## Skill tree (scripts/skill_tree.gd). sk_effects is the merged dictionary, so
## the combat code asks for a multiplier, never for a node id.
var skills: RefCounted = null
var sk_effects: Dictionary = {}
var _roll_end_at := -100.0
var _last_spell_at := -100.0
var _last_shoot_at := -100.0
var _ward_until := -100.0
var _trinity_hits := {}
var _trinity_ready := false
var _charged_hit := false
## Weapon art state: _art_active marks the current attack as an art so the
## shared armed-tick fires the art instead of the normal swing.
var _art_active := false
var _art_yaw := 0.0
var _art_cd_until := -100.0
var _art_key_down := false
var art_uses := 0

## Guard (hold). guard_held is the input, guarding the stance: attacks, rolls
## and teleports drop guard_held so the button has to be pressed again.
var guarding := false
var guard_held := false
var _guard_break_until := -100.0
## Parry windows: _parry_open_until is the live window, _parry_ready_after the
## miss lock. parry_count is read by the probes.
var _parry_open_until := -100.0
var _parry_ready_after := -100.0
var parry_count := 0

## Bleed: bleed is the live bar (0..BLEED_MAX), _bleed_hold the seconds left
## before it starts closing, bleed_bursts how many times it has torn open.
signal bled(amount: float)
var bleed := 0.0
var _bleed_hold := 0.0
var _bleed_lock_until := -100.0
var bleed_bursts := 0

func now_s() -> float:
	return Time.get_ticks_msec() / 1000.0

## A cut lands: buildup toward the burst. Any attacker that carries fangs or
## rusted steel calls this through take_hit.
func bleed_cut(amount: float) -> void:
	if state == "dead" or amount <= 0.0:
		return
	bleed = minf(bleed + amount, BLEED_MAX)
	_bleed_hold = BLEED_HOLD
	if bleed >= BLEED_MAX and now_s() >= _bleed_lock_until:
		_burst_bleed()

## The wound closes on its own once nothing has reopened it for BLEED_HOLD.
func bleed_tick(delta: float) -> void:
	if bleed <= 0.0:
		return
	if _bleed_hold > 0.0:
		_bleed_hold -= delta
		return
	bleed = maxf(bleed - BLEED_DECAY * delta, 0.0)

func _burst_bleed() -> void:
	bleed = 0.0
	_bleed_hold = 0.0
	_bleed_lock_until = now_s() + BLEED_LOCK
	bleed_bursts += 1
	var torn := max_hp * BLEED_BURST
	hp = maxf(hp - torn, 0.0)
	_sfx("hit_heavy", 0.55, 1.0)
	if motor != null:
		motor.add_shake(0.85)
	bled.emit(torn)
	if hp <= 0.0:
		_die()

## Rest and revival close the wound completely.
func clear_bleed() -> void:
	bleed = 0.0
	_bleed_hold = 0.0

func bleed_ratio() -> float:
	return bleed / BLEED_MAX

func sk(key: String, fallback: float) -> float:
	return float(sk_effects.get(key, fallback))

func bind_skills(s: RefCounted) -> void:
	skills = s
	refresh_skills()

func refresh_skills() -> void:
	sk_effects = skills.effects() if skills != null else {}
	if combat != null and not sheet.is_empty():
		combat.max_focus = float(sheet["max_focus"]) + sk("max_focus_bonus", 0.0)
		combat.focus = minf(combat.focus, combat.max_focus)

func _add_focus(n: float) -> void:
	if combat != null and n > 0.0:
		combat.focus = minf(combat.max_focus, combat.focus + n)

## Tri-combat: one sword hit, one bolt and one spell inside the window arm the
## next hit. Any of the three can arrive last.
func _note_hit(kind: String) -> void:
	if sk("trinity_bonus", 0.0) <= 0.0:
		return
	var now := now_s()
	_trinity_hits[kind] = now
	var w := sk("trinity_window", 4.0)
	var all := true
	for k in ["sword", "bolt", "spell"]:
		if now - float(_trinity_hits.get(k, -100.0)) > w:
			all = false
	if all:
		_trinity_ready = true
		_trinity_hits.clear()
var combat: Node
var hitstop: Node
var hitbox_pool: Node
var dust_pool: Node
var _stamina_fallback := 100.0
var _mana_fallback := 100.0
var max_stamina: float:
	get:
		return combat.max_stamina if combat != null else 100.0
var stamina: float:
	get:
		return combat.stamina if combat != null else _stamina_fallback
	set(value):
		if combat != null:
			combat.stamina = value
		else:
			_stamina_fallback = value
var max_mana: float:
	get:
		return combat.max_focus if combat != null else 100.0
var mana: float:
	get:
		return combat.focus if combat != null else _mana_fallback
	set(value):
		if combat != null:
			combat.focus = value
		else:
			_mana_fallback = value
var estus := 3
## Charges the flask refills to at a bonfire. Kindling the flame raises it.
var estus_max := 3
## Charcoal pine resin: charges in the pouch, and the moment the coat burns
## out. A coat is spent the instant it is applied, is not refunded on death,
## and refuses to stack, so the pouch cannot be emptied in one breath.
const RESIN_TIME := 30.0
const RESIN_MULT := 1.45
var resin := 2
var resin_until := -1.0
var resin_light: OmniLight3D = null
var _resin_ember_at := 0.0
## Reinforcement: titanite shards taken off the skeletons and burnt into the
## blade at the fire. Five levels, +8% sword damage each, and a forge glow that
## wakes up once the blade has been worked a few times.
const BLADE_MAX := 5
const BLADE_STEP := 0.08
var blade_level := 0
var blade_light: OmniLight3D = null
var weapon := 0
## Worn talisman ring id, "" for none. Set by the game when equipped or loaded.
var ring := ""

var state := "move"  # move, roll, attack, bow, cast, dead, drink
var state_time := 0.0
var combo_step := 0
var locked_target: Node3D = null

var camera_rig: Node3D
var cam_pivot: Node3D
var camera: Camera3D
var model: Node3D
var anim: AnimationPlayer
var motor: Node
var foot_ik: Node = null
const MODEL_BASE_Y := 0.05
var weapon_tip: Marker3D
var sword_mesh: MeshInstance3D
var staff_mesh: MeshInstance3D
var pistol_cell: MeshInstance3D
var flask: Node3D
var flask_light: OmniLight3D
var flask_slot: BoneAttachment3D
var _drink_healed := false
var muzzle_light: OmniLight3D
var muzzle_flash_fx: Array[Node3D] = []
var muzzle_t := 0.0
var attack_armed := false
var souls_pending := 0

func _ready() -> void:
	add_to_group("player")
	# Physics runs at 30 Hz, the screen at up to 60: interpolate the player and
	# its camera between ticks so motion is smooth (the game root turns it OFF
	# for everything else, which is moved from _process/tweens).
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_ON
	collision_layer = Layers.PLAYER
	collision_mask = Layers.WORLD

	var shape := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.4
	cap.height = 1.7
	shape.shape = cap
	shape.position.y = 0.9
	add_child(shape)

	model = Node3D.new()
	model.position.y = 0.05
	add_child(model)

	_setup_mannequin()
	var blob := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 0.45
	disc.bottom_radius = 0.45
	disc.height = 0.02
	blob.mesh = disc
	var blob_mat := StandardMaterial3D.new()
	blob_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	blob_mat.albedo_color = Color(0, 0, 0, 0.45)
	blob_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	blob.material_override = blob_mat
	blob.position.y = 0.03
	blob.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(blob)

	_setup_weapons()
	_setup_teleport()
	weapon_tip = Marker3D.new()
	weapon_tip.position = Vector3(0.3, 1.3, 0.6)
	model.add_child(weapon_tip)
	_select_weapon(0)

	camera_rig = Node3D.new()
	camera_rig.position = Vector3(0, 1.6, 0)
	add_child(camera_rig)
	cam_pivot = Node3D.new()
	camera_rig.add_child(cam_pivot)
	camera = Camera3D.new()
	camera.position = Vector3(0, 0.6, 3.6)
	cam_pivot.add_child(camera)
	camera.current = true
	# A faint lantern on the player: the world is pitch dark now, and this is
	# what keeps the ground and any creature you walk up to readable.
	var lantern := OmniLight3D.new()
	lantern.name = "Lantern"
	lantern.light_color = Color(1.0, 0.78, 0.5)
	lantern.light_energy = 1.5
	lantern.omni_range = 9.5
	lantern.omni_attenuation = 1.4
	lantern.shadow_enabled = false
	lantern.position = Vector3(0, 0.4, 0.6)
	add_child(lantern)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

	# Native C++ controller: movement, gravity, camera rig.
	if ClassDB.class_exists("PlayerMotor"):
		motor = ClassDB.instantiate("PlayerMotor")
		add_child(motor)
		motor.bind_nodes(self, model, cam_pivot, camera_rig)
	if ClassDB.class_exists("PlayerCombat"):
		combat = ClassDB.instantiate("PlayerCombat")
		combat.name = "Combat"
		add_child(combat)
	if ClassDB.class_exists("HitStop"):
		hitstop = ClassDB.instantiate("HitStop")
		hitstop.name = "HitStop"
		add_child(hitstop)
	if ClassDB.class_exists("FootIk"):
		# Foot IK is player (and boss) only: it costs two rays per tick.
		foot_ik = ClassDB.instantiate("FootIk")
		foot_ik.name = "FootIk"
		foot_ik.configure(0.7, 0.34, 14.0)
		add_child(foot_ik)
	var game := get_parent()
	if game != null and game.get("hitbox_pool") != null:
		hitbox_pool = game.hitbox_pool
	if game != null and game.get("dust_pool") != null:
		dust_pool = game.dust_pool

func _setup_mannequin() -> void:
	# Original animated mannequin: its own rig already matches the UAL clips.
	var u1_scene: PackedScene = load("res://assets/animations/ual1.glb")
	if u1_scene == null:
		return
	var u1_root: Node3D = u1_scene.instantiate()
	model.add_child(u1_root)
	anim = u1_root.find_child("AnimationPlayer", true, false)
	if anim == null:
		return
	anim.root_node = anim.get_parent().get_path()
	# ual2 clips (sword combo, throw, ...) retargeted onto this rig: their raw
	# track paths point at ual2's own Armature, so they never played before.
	var baked = load("res://assets/animations/ual2_on_ual1.tres")
	if baked != null:
		var lib := anim.get_animation_library("")
		for a in baked.get_animation_list():
			lib.add_animation(a, baked.get_animation(a))
	# Bow, spear and spell poses are authored here; the CC0 libraries have none.
	var made := WeaponAnims.install(anim)
	if made > 0:
		print("weapon clips installed: ", made)
	anim.play("Idle")
	rig_root = u1_root
	if STEPPED_ANIM:
		stepper = Node.new()
		stepper.set_script(preload("res://scripts/stepped_anim.gd"))
		stepper.name = "SteppedAnim"
		add_child(stepper)
		stepper.setup(anim, STEP_FPS_LOCOMOTION)

# --- stylised "on twos" animation (see scripts/stepped_anim.gd) ---
# Set STEPPED_ANIM to false for smooth, full-rate animation again.
const STEPPED_ANIM := true
const STEP_FPS_LOCOMOTION := 12.0  # idle / run: the choppy look
const STEP_FPS_ACTION := 20.0      # attacks / roll: still snappy, hit timing stays readable
var stepper: Node = null
var rig_root: Node3D = null

# Locomotion feel
const JOG_REF_SPEED := 4.4      # ground speed at which Jog_Fwd plays at 1.0x (stops foot sliding)
const SPRINT_REF_SPEED := 7.4
const LEAN_JOG := 0.087     # ~5 degrees
const LEAN_SPRINT := 0.192  # ~11 degrees
var _lean := 0.0
var _loco := "Idle"
const LOCOMOTION_CLIPS := ["Idle", "Jog_Fwd", "Sprint"]

func _play(anim_name: String, blend := 0.15, speed := 1.0) -> void:
	if anim == null or not anim.has_animation(anim_name):
		return
	if stepper != null:
		stepper.set_fps(STEP_FPS_LOCOMOTION if anim_name in LOCOMOTION_CLIPS else STEP_FPS_ACTION)
	if anim.current_animation != anim_name:
		anim.speed_scale = 1.0  # clear any locomotion speed matching from the previous clip
		anim.play(anim_name, blend, speed)
		if stepper != null:
			stepper.kick()

var weapon_models: Array[Node3D] = []
var hand_slot: BoneAttachment3D = null

# Quaternius CC0 weapon meshes, parented to the mannequin's right hand bone.
func _setup_weapons() -> void:
	var paths := [
		"res://assets/weapons/Sword_Big.glb",
		"res://assets/weapons/blaster/pistol.glb",
		"res://assets/weapons/Book1_Open.glb",
	]
	# local grip transform per weapon: position, rotation (deg), scale.
	# The source meshes are authored ~5.7 m tall, so the scales are tiny on
	# purpose: they bring a sword to ~1.1 m and the pistol to ~0.3 m, i.e.
	# believable next to a 1.8 m character.
	var fits := [
		[Vector3(0, 0.14, 0), Vector3(25, 0, 0), 0.20],
		[Vector3(0.04, 0.02, -0.02), Vector3(-90, 0, 0), 0.55],
		[Vector3(0.08, 0.06, -0.10), Vector3(-70, 0, 0), 0.32],
	]
	var hand_bone := "J_Bip_R_Hand"
	var u1_root: Node3D = model.get_child(0)
	var skel: Skeleton3D = u1_root.find_child("Skeleton3D", true, false)
	var parents: Array[Node3D] = [u1_root, u1_root, u1_root]
	if skel != null:
		if skel.find_bone(hand_bone) < 0:
			hand_bone = "DEF-hand.R"  # fallback mannequin rig
		hand_slot = BoneAttachment3D.new()
		hand_slot.bone_name = hand_bone
		skel.add_child(hand_slot)
		# weapon order: sword, pistol, spellbook — all in the right hand
		parents[0] = hand_slot
		parents[1] = hand_slot
		parents[2] = hand_slot
	for i in paths.size():
		var ps: PackedScene = load(paths[i])
		var node: Node3D = ps.instantiate() if ps != null else null
		if node == null:
			# fallback: keep a small placeholder box so visibility logic holds
			var mi := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(0.06, 0.9, 0.06)
			mi.mesh = bm
			node = mi
		node.position = fits[i][0]
		node.rotation_degrees = fits[i][1]
		node.scale = Vector3.ONE * fits[i][2]
		parents[i].add_child(node)
		weapon_models.append(node)
		# spellbook: glowing pages for a magical look
		if i == 2:
			for m in node.find_children("*", "MeshInstance3D", true, false):
				var mat := StandardMaterial3D.new()
				mat.albedo_color = Color(0.5, 0.35, 0.8)
				mat.emission_enabled = true
				mat.emission = Color(0.6, 0.3, 1.0)
				mat.emission_energy_multiplier = 1.6
				(m as MeshInstance3D).material_override = mat
		# pistol: gunmetal body with a charged cyan energy cell in the frame
		if i == 1:
			for m in node.find_children("*", "MeshInstance3D", true, false):
				var mat := StandardMaterial3D.new()
				mat.albedo_color = Color(0.34, 0.37, 0.43)
				mat.metallic = 0.85
				mat.roughness = 0.35
				(m as MeshInstance3D).material_override = mat
			var cell := MeshInstance3D.new()
			var cell_mesh := BoxMesh.new()
			cell_mesh.size = Vector3(0.10, 0.10, 0.18)
			cell.mesh = cell_mesh
			cell.position = Vector3(0.0, 0.11, 0.0)
			var cell_mat := StandardMaterial3D.new()
			cell_mat.albedo_color = Color(0.45, 0.9, 1.0)
			cell_mat.emission_enabled = true
			cell_mat.emission = Color(0.35, 0.85, 1.0)
			cell_mat.emission_energy_multiplier = 3.0
			cell.material_override = cell_mat
			node.add_child(cell)
			pistol_cell = cell
	_build_flask(skel)

## Estus flask: a squat amber bottle with a cork, carried in the left hand and
## only shown while drinking. Its glow is what reads at night, since the model
## is forearm-sized.
func _build_flask(skel: Skeleton3D) -> void:
	flask = Node3D.new()
	flask.name = "EstusFlask"
	flask.visible = false
	var hand := "J_Bip_L_Hand"
	if skel == null:
		return
	if skel.find_bone(hand) < 0:
		hand = "DEF-hand.L"
	flask_slot = BoneAttachment3D.new()
	flask_slot.bone_name = hand
	skel.add_child(flask_slot)
	flask_slot.add_child(flask)
	flask.position = Vector3(0.0, 0.10, 0.04)
	flask.rotation_degrees = Vector3(-90, 0, 0)

	var body := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.045
	cyl.bottom_radius = 0.055
	cyl.height = 0.16
	body.mesh = cyl
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.55, 0.30, 0.06, 0.85)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.emission_enabled = true
	glass.emission = Color(1.0, 0.55, 0.10)
	glass.emission_energy_multiplier = 1.2
	glass.roughness = 0.25
	body.material_override = glass
	flask.add_child(body)

	var cork := MeshInstance3D.new()
	var cork_mesh := CylinderMesh.new()
	cork_mesh.top_radius = 0.022
	cork_mesh.bottom_radius = 0.022
	cork_mesh.height = 0.05
	cork.mesh = cork_mesh
	cork.position.y = 0.10
	var cork_mat := StandardMaterial3D.new()
	cork_mat.albedo_color = Color(0.42, 0.30, 0.18)
	cork.material_override = cork_mat
	flask.add_child(cork)

	flask_light = OmniLight3D.new()
	flask_light.light_color = Color(1.0, 0.62, 0.18)
	flask_light.light_energy = 0.0
	flask_light.omni_range = 3.2
	flask_light.shadow_enabled = false
	flask.add_child(flask_light)

func _weapon_mesh(pos: Vector3, sz: Vector3, color: Color, metal: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.position = pos
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.metallic = metal
	m.roughness = 0.3
	mi.material_override = m
	model.add_child(mi)
	return mi

func _select_weapon(i: int) -> void:
	weapon = i
	for w in weapon_models.size():
		weapon_models[w].visible = w == i

# ---------------------------------------------------------------- input

var touch_iv := Vector2.ZERO
var smooth_iv := Vector2.ZERO
var touch_sprint := false
# input buffering: remember queued actions while busy (touch latency compensator)
var buffer_action := ""   # "light" | "heavy" | "roll"
var buffer_time := 0.0
const BUFFER_WINDOW := 0.28

func touch_move(dir: Vector2) -> void:
	touch_iv = dir.limit_length(1.0)

## Hold to raise the blade guard; release to drop it.
func touch_guard(on: bool) -> void:
	set_guard(on)

func set_guard(on: bool) -> void:
	_parry_tick()
	var fresh := on and not guard_held
	guard_held = on
	if not on:
		guarding = false
		return
	if state != "move" or now_s() < _guard_break_until or stamina < GUARD_MIN_STAMINA:
		guarding = false
		return
	guarding = true
	# Only a fresh press opens a parry window; draining the button or holding it
	# through a fight is a plain block.
	if fresh and now_s() >= _parry_ready_after:
		_parry_open_until = now_s() + PARRY_WINDOW
	_play("Guard", 0.12)

## Close a parry window that met nothing and lock the next parry for a beat.
## Checked lazily so it holds even when no physics tick intervenes.
func _parry_tick() -> void:
	if _parry_open_until > -100.0 and now_s() >= _parry_open_until:
		_parry_open_until = -100.0
		_parry_ready_after = now_s() + PARRY_MISS_LOCK

func _drop_guard() -> void:
	guarding = false
	guard_held = false
	# A roll, a swing or a broken stance spends the parry press with it.
	_parry_open_until = -100.0

## True when the blow arrives from the half-circle the player is facing.
func _front_hit(from: Vector3) -> bool:
	var to_att := from - global_position
	to_att.y = 0.0
	if to_att.length_squared() < 0.0001:
		return false
	var yaw := model.rotation.y if model != null else 0.0
	var front := Vector3(-sin(yaw), 0.0, -cos(yaw))
	return front.dot(to_att.normalized()) > GUARD_ARC_DOT

## A parried blow: no damage, the attacker reels, the guard drops and the parry
## is locked until the miss timer runs out. The punish is left to the riposte.
func _parried(attacker: Node, from: Vector3) -> void:
	_parry_open_until = -100.0
	_parry_ready_after = now_s() + PARRY_MISS_LOCK
	parry_count += 1
	_spend_stamina(PARRY_STAMINA)
	_sfx("hit_heavy", 1.6, 0.75)
	if attacker != null and is_instance_valid(attacker) and attacker.has_method("on_parried"):
		attacker.on_parried(global_position)
	var game := get_parent()
	if game != null and game.has_method("spawn_parry_fx"):
		game.spawn_parry_fx(global_position + Vector3(0, 1.35, 0))
	_drop_guard()
	if motor != null:
		motor.add_shake(0.35)

func _spend_stamina(raw: float) -> void:
	if combat != null:
		combat.drain_stamina(raw)
	else:
		_stamina_fallback = maxf(0.0, _stamina_fallback - raw)

func touch_roll() -> void:
	if state == "move" and stamina >= roll_cost():
		_start_roll(touch_iv)
	else:
		buffer_action = "roll"
		buffer_time = BUFFER_WINDOW

func touch_estus() -> void:
	if state == "move" and estus > 0 and hp < max_hp:
		_drink()

## Seconds left on the coat, zero when the blade is cold.
func resin_left() -> float:
	return maxf(0.0, resin_until - now_s())

func resin_lit() -> bool:
	return resin_left() > 0.0

## Sword damage multiplier from the reinforcement level: +8% a level, +40% at
## +5. Pistol and sorcery keep their own numbers untouched.
func blade_mult() -> float:
	return 1.0 + BLADE_STEP * float(blade_level)

func blade_maxed() -> bool:
	return blade_level >= BLADE_MAX

## The edge cooler colour: the sparks drift from steel-white to forge amber as
## the blade is worked deeper.
func blade_spark_color(resin: bool) -> Color:
	if resin:
		return Color(1.0, 0.5, 0.16)
	return Color(0.9, 0.92, 1.0).lerp(Color(1.0, 0.76, 0.38), 0.62 * float(blade_level) / float(BLADE_MAX))

## Coats the blade in pine resin: one charge buys thirty seconds of fire on
## every sword blow. Refused with the pistol or staff out — there is no blade
## to coat — and while the last coat still burns.
func use_resin() -> bool:
	if resin <= 0 or resin_lit() or state != "move" or weapon != 0:
		return false
	resin -= 1
	resin_until = now_s() + RESIN_TIME
	_resin_light_setup()
	resin_light.light_energy = 2.6
	_play("Cast_Charge", 0.12, 1.3)
	_sfx("magic", 1.25)
	hit_sparks(weapon_tip.global_position, Color(1.0, 0.45, 0.12))
	var g := get_parent()
	if g != null and g.has_method("_toast_line"):
		g.call("_toast_line", "الراتنج يشتعل — السيف مشتعل ٣٠ ثانية")
	return true

func touch_resin() -> void:
	use_resin()

func _resin_light_setup() -> void:
	if resin_light != null:
		return
	resin_light = OmniLight3D.new()
	resin_light.light_color = Color(1.0, 0.45, 0.14)
	resin_light.omni_range = 4.5
	resin_light.shadow_enabled = false
	resin_light.light_energy = 0.0
	weapon_tip.add_child(resin_light)

func touch_light() -> void:
	if state == "move" and _start_attack(false):
		return
	buffer_action = "light"
	buffer_time = BUFFER_WINDOW

func touch_heavy() -> void:
	if state == "move" and _start_attack(true):
		return
	buffer_action = "heavy"
	buffer_time = BUFFER_WINDOW

func touch_weapon(i: int) -> void:
	_select_weapon(i)

func touch_cycle_weapon() -> void:
	if state != "move":
		return
	_select_weapon((weapon + 1) % WEAPON_NAMES.size())

func touch_lock_on() -> void:
	if state == "move":
		_toggle_lock_on()

func touch_camera(dx: float, dy: float) -> void:
	if motor != null:
		motor.add_camera_delta(dx, dy, 0.006)
	else:
		_cam_yaw -= dx * 0.006
		_cam_pitch = clampf(_cam_pitch - dy * 0.006, -0.9, 0.9)

func _unhandled_input(event: InputEvent) -> void:
	if state == "dead":
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		if motor != null:
			motor.add_camera_delta(event.relative.x, event.relative.y, 0.0025)
		else:
			_cam_yaw -= event.relative.x * 0.0025
			_cam_pitch = clampf(_cam_pitch - event.relative.y * 0.0025, -0.9, 0.9)
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_LEFT and state == "move":
			_start_attack(false)
		elif event.button_index == MOUSE_BUTTON_RIGHT and state == "move":
			_start_attack(true)

var _cam_yaw := 0.0
var _cam_pitch := 0.0

func _physics_process(delta: float) -> void:
	if state == "dead":
		return
	if buffer_time > 0.0:
		buffer_time -= delta
	if combat != null:
		combat.tick(delta)
	bleed_tick(delta)
	_update_foot_ik(delta)

	if Input.is_key_pressed(KEY_1): _select_weapon(0)
	elif Input.is_key_pressed(KEY_2): _select_weapon(1)
	elif Input.is_key_pressed(KEY_3): _select_weapon(2)
	if Input.is_key_pressed(KEY_Q) and state == "move":
		_toggle_lock_on()
	var art_key := Input.is_key_pressed(KEY_V)
	if art_key and not _art_key_down:
		use_art()
	_art_key_down = art_key
	# Hold C to guard. Committed actions (roll, attack, drink) drop the stance.
	var want_guard := Input.is_key_pressed(KEY_C)
	if want_guard != guard_held:
		set_guard(want_guard)
	if state != "move":
		guarding = false

	match state:
		"move":
			_move_state(delta)
			_flush_buffer()
		"roll":
			_roll_state(delta)
			move_and_slide()
		"tp":
			_tp_state(delta)
			move_and_slide()
		"attack", "shoot", "cast", "art":
			state_time -= delta
			if state == "art":
				var prog := clampf(1.0 - state_time / ART_SWEEP_TIME, 0.0, 1.0)
				model.rotation.y = _art_yaw + TAU * prog
			if attack_armed and state_time < _armed_at:
				attack_armed = false
				if _art_active:
					_do_art_effect()
				else:
					_do_weapon_effect()
			if state_time <= 0.0:
				if state == "art":
					model.rotation.y = _art_yaw
				state = "move"
			_action_physics(delta)
			move_and_slide()
		"drink":
			_drink_tick(delta)
			# Only a shuffle while the flask is up: the point of the drink is
			# that standing still in front of a knight is the risk.
			var iv := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
			if Input.is_key_pressed(KEY_A): iv.x -= 1
			if Input.is_key_pressed(KEY_D): iv.x += 1
			if Input.is_key_pressed(KEY_W): iv.y -= 1
			if Input.is_key_pressed(KEY_S): iv.y += 1
			if touch_iv.length_squared() > 0.01:
				iv = touch_iv
			iv = (iv * DRINK_MOVE_SCALE).limit_length(1.0)
			smooth_iv = smooth_iv.lerp(iv, minf(1.0, delta * 20.0))
			if motor != null:
				motor.tick(delta, smooth_iv, false, locked_target)
			_action_physics(delta)
			move_and_slide()
	_footsteps(delta)
	if locked_target != null and not _lock_target_alive(locked_target):
		# The knight died (or was freed): drop the lock instead of strafing a corpse.
		locked_target = null
		if lock_marker != null:
			lock_marker.visible = false
	_process_camera(delta)
	if lock_marker != null and locked_target != null and is_instance_valid(locked_target):
		var h := _lock_height()
		lock_marker.global_position = locked_target.global_position + Vector3.UP * (h + 0.35)
		lock_marker.rotate_y(get_physics_process_delta_time() * 2.0)
		var d := locked_target.global_position.distance_to(global_position)
		if lock_mat != null:
			if d < 3.4:
				lock_mat.albedo_color = Color(0.45, 1.0, 0.45, 0.95)
			elif d < 9.0:
				lock_mat.albedo_color = Color(0.95, 0.8, 0.25, 0.9)
			else:
				lock_mat.albedo_color = Color(0.95, 0.4, 0.3, 0.85)

## Body height of the locked target (the bestiary sizes each species), so the
## reticle clears a knight's head and sits on top of a cyclops.
func _lock_height() -> float:
	var h = null
	if locked_target != null and is_instance_valid(locked_target):
		h = locked_target.get("height")
	return float(h) if h != null else 1.7

## Footsteps: the only steady sound in the game, so it is driven by distance
## travelled rather than a timer, and it stops the moment the body stops.
func _footsteps(delta: float) -> void:
	var speed := Vector2(velocity.x, velocity.z).length()
	if not is_on_floor() or speed < 1.5:
		_step_t = 0.0
		return
	_step_t += delta * speed
	var stride := 1.9
	if _step_t >= stride:
		_step_t = 0.0
		_sfx("step", randf_range(0.9, 1.1), 0.5 if speed < 6.0 else 0.75)
		if speed >= 6.0:
			_spawn_dust()

## A sprinting footstep kicks up a puff; walking keeps the boots quiet visually
## as well, so the dust reads as effort rather than a constant haze.
func _spawn_dust() -> void:
	if dust_pool == null:
		return
	var puff: Node3D = dust_pool.acquire()
	if puff == null:
		return
	puff.pool = dust_pool
	puff.global_position = global_position + Vector3(randf_range(-0.12, 0.12), 0.04, randf_range(-0.12, 0.12))


## While attacking / casting / drinking the C++ motor is not running, so
## nothing used to slow the body down or pull it to the ground: a sprint into a
## swing slid on at full speed, and an attack in mid-air hovered. This adds
## friction (the lunge below decays through it) and gravity.
const ACTION_FRICTION := 28.0
const LUNGE_LIGHT := 3.2
const LUNGE_HEAVY := 5.0

func _action_physics(delta: float) -> void:
	if is_on_floor():
		velocity.y = -2.0
	else:
		velocity.y = maxf(velocity.y - GRAVITY * FALL_GRAVITY_MULT * delta, -TERMINAL_FALL)
	var h := Vector2(velocity.x, velocity.z).move_toward(Vector2.ZERO, ACTION_FRICTION * delta)
	velocity.x = h.x
	velocity.z = h.y

## Melee attack assist: turn toward the lock-on target, or toward where the
## stick / keys point, then step forward a little so the swing has weight and
## closes the gap (the "lunge" of a dash strike). Uses the model's visible
## front (+Z), the same axis the motor turns toward when running.
func _attack_assist(heavy: bool) -> void:
	var d := Vector3.ZERO
	if locked_target != null and is_instance_valid(locked_target):
		d = locked_target.global_position - global_position
	else:
		var iv := touch_iv
		if iv.length_squared() < 0.01:
			iv = Vector2.ZERO
			if Input.is_key_pressed(KEY_A): iv.x -= 1
			if Input.is_key_pressed(KEY_D): iv.x += 1
			if Input.is_key_pressed(KEY_W): iv.y -= 1
			if Input.is_key_pressed(KEY_S): iv.y += 1
		if iv.length_squared() > 0.01:
			d = _basis_yaw() * Vector3(iv.x, 0, iv.y)
	d.y = 0.0
	if d.length_squared() < 0.0001:
		var yaw := model.rotation.y
		d = Vector3(-sin(yaw), 0.0, -cos(yaw))
	else:
		d = d.normalized()
		model.rotation.y = atan2(-d.x, -d.z)
	var lunge := LUNGE_HEAVY if heavy else LUNGE_LIGHT
	velocity.x = d.x * lunge
	velocity.z = d.z * lunge

func _flush_buffer() -> void:
	if buffer_time <= 0.0:
		return
	if state != "move":
		return
	match buffer_action:
		"light":
			_start_attack(false)
		"heavy":
			_start_attack(true)
		"shoot":
			_start_attack(false)
		"cast":
			_start_attack(false)
		"roll":
			if stamina >= ROLL_COST:
				_start_roll(touch_iv)
	buffer_action = ""
	buffer_time = 0.0

func _move_state(delta: float) -> void:
	_parry_tick()
	if guard_held and not guarding and now_s() >= _guard_break_until and stamina >= GUARD_MIN_STAMINA:
		guarding = true
	var iv := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	if Input.is_key_pressed(KEY_A): iv.x -= 1
	if Input.is_key_pressed(KEY_D): iv.x += 1
	if Input.is_key_pressed(KEY_W): iv.y -= 1
	if Input.is_key_pressed(KEY_S): iv.y += 1
	if touch_iv.length_squared() > 0.01:
		iv = touch_iv
	# Running costs nothing: the stamina bar is for fighting and dodging.
	var sprinting := Input.is_key_pressed(KEY_SHIFT) or touch_sprint
	sprinting = sprinting and iv != Vector2.ZERO
	# With the blade up the player shuffles: half speed, no sprint.
	if guarding:
		sprinting = false
		iv *= GUARD_MOVE_SCALE

	# All kinematics (gravity, acceleration, facing, move_and_slide) run in C++.
	var planar := 0.0
	iv = iv.limit_length(1.0)
	# smooth the raw finger vector so direction changes ease in
	# fast enough to feel direct, gentle enough to stop joystick jitter
	smooth_iv = smooth_iv.lerp(iv, minf(1.0, delta * 26.0))
	if smooth_iv.length() < 0.06:
		smooth_iv = Vector2.ZERO
	if motor != null:
		motor.tick(delta, smooth_iv, sprinting, locked_target)
		planar = Vector2(velocity.x, velocity.z).length()
	if guarding:
		_play("Guard", 0.12)
	else:
		_update_locomotion(planar)

	if Input.is_key_pressed(KEY_SPACE) and stamina >= ROLL_COST:
		_start_roll(iv)
	elif Input.is_key_pressed(KEY_F) and estus > 0 and hp < max_hp:
		_drink()
	elif Input.is_key_pressed(KEY_T) and resin > 0 and not resin_lit() and weapon == 0:
		use_resin()

## Picks Idle / Jog / Sprint with hysteresis (no flicker between clips around a
## threshold) and scales playback to the real ground speed so feet do not slide.
func _update_locomotion(planar: float) -> void:
	match _loco:
		"Idle":
			if planar > 0.6:
				_loco = "Sprint" if planar > SPRINT_SPEED * 0.85 else "Jog_Fwd"
		"Jog_Fwd":
			if planar < 0.35:
				_loco = "Idle"
			elif planar > SPRINT_SPEED * 0.85:
				_loco = "Sprint"
		"Sprint":
			if planar < 0.35:
				_loco = "Idle"
			elif planar < SPRINT_SPEED * 0.7:
				_loco = "Jog_Fwd"
	_play(_loco)
	if anim == null:
		return
	match _loco:
		"Jog_Fwd":
			anim.speed_scale = clampf(planar / JOG_REF_SPEED, 0.6, 1.3)
		"Sprint":
			anim.speed_scale = clampf(planar / SPRINT_REF_SPEED, 0.85, 1.15)
		_:
			anim.speed_scale = 1.0

## Per-frame (not per physics tick) visual polish: lean the rig into the run.
## The body keeps moving at the physics rate; only the look is smoothed here.
func _process(delta: float) -> void:
	if muzzle_t > 0.0:
		muzzle_t -= delta
		if muzzle_t <= 0.0:
			if muzzle_light != null:
				muzzle_light.visible = false
			for q in muzzle_flash_fx:
				q.visible = false
	if resin_light != null:
		var left := resin_left()
		if left > 0.0:
			# A slow ember pulse, dimming over the last three seconds so the
			# coat is felt running out rather than vanishing.
			var breathe := 0.85 + 0.15 * sin(Time.get_ticks_msec() * 0.011)
			resin_light.light_energy = (2.6 if left > 3.0 else 1.2 + left * 0.45) * breathe
			_resin_ember_at -= delta
			if _resin_ember_at <= 0.0:
				_resin_ember_at = 0.22
				var trail: Node = get_parent().get("fx")
				if trail != null:
					trail.sparks(weapon_tip.global_position, Color(1.0, 0.5, 0.15), 2)
		elif resin_light.light_energy > 0.0:
			resin_light.light_energy = 0.0
			hit_sparks(weapon_tip.global_position, Color(0.7, 0.62, 0.55))
	# Forge glow: a reinforced blade keeps a faint ember on the edge, steady so
	# it reads as the weapon's nature rather than a buff running out.
	if blade_level >= 3:
		if blade_light == null:
			blade_light = OmniLight3D.new()
			blade_light.light_color = Color(1.0, 0.62, 0.28)
			blade_light.omni_range = 2.6
			blade_light.shadow_enabled = false
			blade_light.light_energy = 0.0
			weapon_tip.add_child(blade_light)
		var forge_pulse := 0.86 + 0.14 * sin(Time.get_ticks_msec() * 0.005)
		blade_light.light_energy = 0.17 * float(blade_level - 2) * forge_pulse
	elif blade_light != null:
		blade_light.light_energy = 0.0
	if rig_root == null:
		return
	var target := 0.0
	if state == "move":
		var planar := Vector2(velocity.x, velocity.z).length()
		var t := clampf((planar - JOG_REF_SPEED) / (SPRINT_REF_SPEED - JOG_REF_SPEED), 0.0, 1.0)
		target = lerpf(LEAN_JOG, LEAN_SPRINT, t) * clampf(planar / JOG_REF_SPEED, 0.0, 1.0)
	_lean = lerpf(_lean, target, 1.0 - exp(-10.0 * delta))
	rig_root.rotation.x = _lean

func _basis_yaw() -> Basis:
	if motor != null:
		return Basis(Vector3.UP, motor.get_yaw())
	return Basis(Vector3.UP, _cam_yaw)

func _start_roll(iv: Vector2) -> void:
	if not combat.try_spend_stamina(roll_cost()):
		return
	_drop_guard()
	combat.start_roll()
	state = "roll"
	state_time = 0.55
	var d := Vector3(iv.x, 0, iv.y)
	if d == Vector3.ZERO:
		d = Vector3.FORWARD
	roll_dir = (_basis_yaw() * d).normalized()
	velocity.x = roll_dir.x * ROLL_SPEED
	velocity.z = roll_dir.z * ROLL_SPEED
	_play("Roll_RM", 0.05)

var roll_dir := Vector3.FORWARD
var dead_immune := false

# --- teleport dodge: 3 charges, then a 7 s cooldown (logic in C++) ---
const TP_DISTANCE := 4.6
const TP_TIME := 0.22
const TP_COST := 10.0
var teleport: Node = null
var tp_dir := Vector3.FORWARD
var tp_fx_timer := 0.0
const TP_SHADER := preload("res://assets/shaders/teleport_scan.gdshader")
const TP_FX := preload("res://scripts/tp_fx.gd")

func _setup_teleport() -> void:
	if ClassDB.class_exists("TeleportDodge"):
		teleport = ClassDB.instantiate("TeleportDodge")
		add_child(teleport)

func tp_charges() -> int:
	return int(teleport.get_charges()) if teleport != null else 0

func touch_dash() -> void:
	if state != "move" or teleport == null:
		return
	if stamina < TP_COST:
		return
	if not teleport.try_use():
		return
	_drop_guard()
	combat.try_spend_stamina(TP_COST)
	combat.start_roll()  # i-frames for the whole blink
	var d := Vector3(touch_iv.x, 0, touch_iv.y)
	if d.length() < 0.1:
		d = Vector3(-model.global_basis.z.x, 0, -model.global_basis.z.z)
	tp_dir = d.normalized()
	model.rotation.y = atan2(-tp_dir.x, -tp_dir.z)
	state = "tp"
	state_time = TP_TIME
	tp_fx_timer = 0.0
	_play("Roll_RM", 0.02, 1.8)
	_spawn_tp_fx()

func _tp_state(delta: float) -> void:
	state_time -= delta
	var speed := TP_DISTANCE / TP_TIME
	velocity.x = tp_dir.x * speed
	velocity.z = tp_dir.z * speed
	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	tp_fx_timer -= delta
	if tp_fx_timer <= 0.0:
		tp_fx_timer = 0.07
		_spawn_tp_fx()
	if state_time <= 0.0:
		combat.end_roll()
		_roll_end_at = now_s()
		_add_focus(sk("roll_focus_bonus", 0.0))
		state = "move"
		_spawn_tp_fx()

func _spawn_tp_fx() -> void:
	var vei1 := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.55
	cyl.bottom_radius = 0.55
	cyl.height = 1.9
	cyl.radial_segments = 24
	vei1.mesh = cyl
	var mat := ShaderMaterial.new()
	mat.shader = TP_SHADER
	mat.set_shader_parameter("line_width", 0.55)
	mat.set_shader_parameter("row_count", 90.0)
	mat.set_shader_parameter("density", 0.95)
	mat.set_shader_parameter("alpha_gain", 0.9)
	vei1.material_override = mat
	vei1.set_script(TP_FX)
	get_parent().add_child(vei1)
	vei1.global_position = global_position + Vector3(0, 0.95, 0)

func _roll_state(delta: float) -> void:
	state_time -= delta
	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	velocity.x = roll_dir.x * ROLL_SPEED * pow(clampf(state_time / 0.55, 0.0, 1.0), 0.65) + roll_dir.x * 1.5
	velocity.z = roll_dir.z * ROLL_SPEED * pow(clampf(state_time / 0.55, 0.0, 1.0), 0.65) + roll_dir.z * 1.5
	model.rotation.y = atan2(-roll_dir.x, -roll_dir.z)
	if state_time <= 0.0:
		combat.end_roll()
		_roll_end_at = now_s()
		_add_focus(sk("roll_focus_bonus", 0.0))
		state = "move"

func roll_cost() -> float:
	return float(sheet.get("roll_cost", ROLL_COST)) * Talismans.scale(ring, "roll_cost")

func _drink() -> void:
	estus -= 1
	state = "drink"
	state_time = DRINK_TIME
	_drink_healed = false
	if flask != null:
		flask.visible = true
	_play("Drink", 0.12)
	_sfx("drink")

## The heal lands at the gulp, partway up the raise. Returns false when the
## drink is still only being raised, so the HUD can show it as pending.
func _drink_tick(delta: float) -> void:
	var elapsed := DRINK_TIME - state_time
	if not _drink_healed and elapsed >= DRINK_GULP_FROM:
		_drink_healed = true
		hp = minf(max_hp, hp + float(sheet.get("estus_heal", 60.0)) * Talismans.scale(ring, "estus_heal"))
		_estus_burst()
	if flask_light != null:
		var glow := 0.0
		if elapsed >= DRINK_GULP_FROM:
			glow = 3.2 * clampf(1.0 - (elapsed - DRINK_GULP_FROM) / 0.45, 0.0, 1.0)
		elif elapsed >= 0.2:
			glow = 1.0 * clampf((elapsed - 0.2) / 0.3, 0.0, 1.0)
		flask_light.light_energy = glow
	state_time -= delta
	if state_time <= 0.0:
		_end_drink()

func _end_drink() -> void:
	state = "move"
	state_time = 0.0
	if flask != null:
		flask.visible = false
	if flask_light != null:
		flask_light.light_energy = 0.0

## A hit that lands mid-drink takes the whole swallow: the charge is already
## spent, so the flask goes down without the heal.
func interrupt_drink() -> bool:
	if state != "drink":
		return false
	_end_drink()
	return true

func _estus_burst() -> void:
	var game := get_parent()
	if game != null and game.has_method("spawn_heal_fx"):
		game.spawn_heal_fx(global_position)

## Called by the game when a point is spent or a save is loaded: recompute every
## derived value once and push it onto the combat node and the motor.
func bind_stats(s: RefCounted) -> void:
	stats = s
	refresh_stats()

func refresh_stats() -> void:
	if stats == null:
		return
	sheet = stats.derived()
	var old_max := max_hp
	max_hp = maxf(float(sheet["max_hp"]) + bonus_hp - hollow_cut, 1.0)
	# A vitality point heals by the amount the bar grew; a lower cap clamps.
	hp = clampf(hp + (max_hp - old_max), 1.0, max_hp)
	if combat != null:
		combat.max_stamina = float(sheet["max_stamina"])
		combat.max_focus = float(sheet["max_focus"]) + sk("max_focus_bonus", 0.0)
		combat.set_stamina_regen(float(sheet["stamina_regen"]))
		combat.set_focus_regen(float(sheet["focus_regen"]))
		combat.set_iframes(float(sheet["iframe_start"]), float(sheet["iframe_end"]))
	if motor != null:
		motor.set_speed_scale(float(sheet["move_scale"]))

## The curse takes its cut of the cap; a heal never fills past what is left.
func set_hollow_cut(cut: float) -> void:
	cut = maxf(cut, 0.0)
	if is_equal_approx(cut, hollow_cut):
		return
	max_hp = maxf(max_hp + (hollow_cut - cut), 1.0)
	hollow_cut = cut
	hp = clampf(hp, 1.0, max_hp)

func _start_attack(heavy: bool) -> bool:
	_charged_hit = false
	_art_active = false
	_drop_guard()
	if weapon == 2:
		if not combat.try_spend_focus(CAST_FOCUS * sk("focus_cost_scale", 1.0), CAST_STAMINA):
			blocked_at = Time.get_ticks_msec()
			return false
	elif not combat.try_spend_stamina(maxf(1.0, (HEAVY_COST if heavy else LIGHT_COST) + (sk("heavy_cost_bonus", 0.0) if heavy else 0.0))):
		blocked_at = Time.get_ticks_msec()
		return false
	# Charged Blade: a sword HVY may pay focus on top of stamina for +35%.
	if weapon == 0 and heavy and sk("charged_blade_mult", 1.0) > 1.0:
		if combat.try_spend_focus(sk("charged_blade_cost", 0.0), 0.0):
			_charged_hit = true
	attack_heavy = heavy
	attack_armed = true
	if weapon == 1:
		state = "shoot"
		_sfx("pistol", randf_range(0.96, 1.05))
		var qs := float(sheet.get("shoot_scale", 1.0)) * sk("shoot_scale", 1.0)
		state_time = 0.34 * qs
		_armed_at = 0.09 * qs
		_play("Pistol_Fire", 0.03, 1.0)
	elif weapon == 2:
		state = "cast"
		_sfx("magic", randf_range(0.96, 1.05))
		state_time = 0.7 * sk("cast_scale", 1.0)
		_armed_at = 0.4 * sk("cast_scale", 1.0)
		_play("Cast_Charge", 0.1, 1.05)
	else:
		state = "attack"
		_sfx("swing", randf_range(0.92, 1.08) if not heavy else 0.8)
		state_time = (0.5 if heavy else 0.38) * float(sheet.get("action_scale", 1.0))
		_armed_at = state_time * 0.45
		_attack_assist(heavy)
		if heavy:
			_play("Sword_Dash_RM", 0.05, 1.1)
		else:
			combo_step = (combo_step + 1) % 3
			_play(["Sword_Regular_A", "Sword_Regular_B", "Sword_Regular_C"][combo_step], 0.05, 1.2)
	return true

var attack_heavy := false
var _armed_at := 0.0
## Last enemy this player touched: the bottom bar follows it until it dies.
var focus_target: Node3D = null

func art_cost() -> float:
	return ART_COST * sk("focus_cost_scale", 1.0)

func art_ready() -> bool:
	return state == "move" and now_s() >= _art_cd_until and combat != null and combat.focus >= art_cost()

## Fires the equipped weapon's art. Refused while committed to another action,
## during the cooldown, or when focus cannot cover the price.
func use_art() -> bool:
	if state != "move" or now_s() < _art_cd_until or combat == null:
		return false
	if not combat.try_spend_focus(art_cost(), 0.0):
		return false
	_drop_guard()
	art_uses += 1
	_art_cd_until = now_s() + ART_COOLDOWN
	_art_active = true
	_art_yaw = model.rotation.y
	attack_armed = true
	attack_heavy = false
	if weapon == 0:
		state = "art"
		state_time = ART_SWEEP_TIME
		_armed_at = ART_SWEEP_ARM
		_sfx("swing", 0.72)
		_play("Sword_Dash_RM", 0.05, 1.35)
	elif weapon == 1:
		state = "shoot"
		state_time = 0.36
		_armed_at = 0.08
		_sfx("pistol", 0.9)
		_play("Pistol_Fire", 0.03, 1.0)
	else:
		state = "cast"
		state_time = 0.64
		_armed_at = 0.36
		_sfx("magic", 0.86)
		_play("Cast_Charge", 0.1, 0.95)
	var g := get_parent()
	if g != null and g.has_method("_toast_line"):
		g.call("_toast_line", "فن السلاح — %s" % ART_NAMES[weapon])
	return true

func touch_art() -> void:
	use_art()

func _do_art_effect() -> void:
	_art_active = false
	if weapon == 0:
		var mult := sk("heavy_mult", 1.0) * blade_mult()
		var dmg := 44.0 * float(sheet.get("heavy_mult", 1.0)) * mult
		_melee_spin(3.1, dmg)
		_swing_fx(Color(1.0, 0.88, 0.62))
		var fx: Node = get_parent().get("fx")
		if fx != null:
			fx.cast(global_position + Vector3(0, 1.1, 0), Color(1.0, 0.82, 0.5), true)
	elif weapon == 1:
		_muzzle_flash()
		var dmg := 26.0 * float(sheet.get("gun_mult", 1.0)) * sk("gun_mult", 1.0)
		var speed := float(sheet.get("bolt_speed", 95.0)) * 0.85
		for i in 3:
			_shoot("bolt", dmg, speed, Color(0.55, 0.88, 1.0), 0, (i - 1) * 0.17)
		var fx: Node = get_parent().get("fx")
		if fx != null:
			fx.sparks(weapon_tip.global_position, Color(0.6, 0.9, 1.0), 9)
	else:
		_play("Cast_Release", 0.04, 1.1)
		cast_fx(weapon_tip.global_position, Color(1.0, 0.5, 0.15))
		var mult := sk("spell_mult", 1.0)
		var dmg := 30.0 * mult
		for i in 6:
			_shoot("fireball", dmg, 17.0, Color(1.0, 0.45, 0.1), 0, TAU * float(i) / 6.0, 0.85)
		_last_spell_at = now_s()

## Sword art: one blow that ignores facing, hitting everything around the body
## in reach — and breakables, so the illusory wall answers it too.
func _melee_spin(reach: float, dmg: float) -> void:
	var landed := false
	for e in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(e) or not e.has_method("take_hit"):
			continue
		var to_e: Vector3 = e.global_position - global_position
		to_e.y = 0
		if to_e.length() < reach:
			e.take_hit(dmg, global_position)
			hit_sparks(e.global_position + Vector3(0, 1.0, 0), Color(1.0, 0.82, 0.5))
			focus_target = e
			landed = true
	for b in get_tree().get_nodes_in_group("breakables"):
		if not is_instance_valid(b) or not b.has_method("take_hit"):
			continue
		if b.has_method("is_open") and b.is_open():
			continue
		var to_b: Vector3 = b.global_position - global_position
		to_b.y = 0
		if to_b.length() < reach + 1.5:
			b.take_hit(dmg, global_position)
			hit_sparks(b.global_position + Vector3(0, 1.2, 0), Color(0.72, 0.55, 1.0))
	if landed and hitstop != null:
		hitstop.trigger(HITSTOP_HEAVY)

func _do_weapon_effect() -> void:
	if weapon == 0:
		var mult := sk("sword_mult", 1.0)
		if attack_heavy:
			mult *= sk("heavy_mult", 1.0)
		if _charged_hit:
			mult *= sk("charged_blade_mult", 1.0)
		if not attack_heavy:
			mult *= 1.0 + sk("combo_bonus", 0.0) * float(combo_step)
		var now := now_s()
		if now - _roll_end_at <= 0.35:
			mult *= 1.0 + sk("roll_attack", 0.0)
		if now - _last_spell_at <= sk("after_spell_window", 2.0):
			mult *= 1.0 + sk("after_spell_bonus", 0.0)
		if _trinity_ready:
			mult *= 1.0 + sk("trinity_bonus", 0.0)
			_trinity_ready = false
		if resin_lit():
			mult *= RESIN_MULT
		mult *= blade_mult()
		var dmg := (40.0 if attack_heavy else 24.0) * float(sheet.get("heavy_mult" if attack_heavy else "sword_mult", 1.0)) * mult
		_melee_hit(2.1, dmg)
		_swing_fx(blade_spark_color(resin_lit()))
	elif weapon == 1:
		_muzzle_flash()
		var lock_mul := 1.0
		if locked_target != null:
			lock_mul += float(sheet.get("lock_bonus", 0.0)) + sk("lock_bonus_bonus", 0.0)
		var mult := sk("gun_mult", 1.0)
		if now_s() - _roll_end_at <= 0.35:
			mult *= 1.0 + sk("roll_gun_bonus", 0.0)
		if sk("magic_round_mult", 1.0) > 1.0 and combat.try_spend_focus(sk("magic_round_cost", 0.0), 0.0):
			mult *= sk("magic_round_mult", 1.0)
		var dmg := (46.0 if attack_heavy else 34.0) * float(sheet.get("gun_mult", 1.0)) * lock_mul * mult
		_shoot("bolt", dmg, float(sheet.get("bolt_speed", 95.0)), Color(0.55, 0.88, 1.0), int(sk("bolt_pierce_bonus", 0.0)))
		var fx: Node = get_parent().get("fx")
		if fx != null:
			fx.sparks(weapon_tip.global_position, Color(0.6, 0.9, 1.0), 4)
	elif weapon == 2:
		_play("Cast_Release", 0.04, 1.3)
		cast_fx(weapon_tip.global_position, Color(1.0, 0.5, 0.15))
		var mult := sk("spell_mult", 1.0)
		if attack_heavy and sk("overcharge_mult", 1.0) > 1.0:
			if combat.try_spend_focus(sk("overcharge_cost", 0.0), 0.0):
				mult *= sk("overcharge_mult", 1.0)
		if sk("ward_reduction_bonus", 0.0) > 0.0 and combat.try_spend_focus(12.0, 0.0):
			_ward_until = now_s() + sk("ward_time_bonus", 4.0)
		_last_spell_at = now_s()
		_shoot("fireball", 46.0 * mult, 20.0, Color(1.0, 0.45, 0.1), 0)

## Foot IK: two probes under the feet, the lower one wins, so the character
## stands on the step instead of sinking into it or floating over it.
func _update_foot_ik(delta: float) -> void:
	if foot_ik == null or model == null:
		return
	var space := get_world_3d().direct_space_state
	if space == null:
		return
	var ly := _ground_y(-0.18, space)
	var ry := _ground_y(0.18, space)
	var off: float = foot_ik.solve(ly, ry, global_position.y + MODEL_BASE_Y, delta)
	model.position.y = MODEL_BASE_Y + off

func _ground_y(side: float, space: PhysicsDirectSpaceState3D) -> float:
	var from := global_position + Vector3(side, 0.65, 0)
	var q := PhysicsRayQueryParameters3D.create(from, from + Vector3(0, -1.5, 0), Layers.WORLD)
	q.exclude = [get_rid()]
	var hit: Dictionary = space.intersect_ray(q)
	if hit.is_empty():
		return from.y
	return float(hit["position"].y)

func _melee_hit(reach: float, dmg: float) -> void:
	var fwd := -model.global_transform.basis.z
	fwd.y = 0
	fwd = fwd.normalized()
	var targets := get_tree().get_nodes_in_group("enemies")
	var positions := PackedVector3Array()
	for e in targets:
		positions.push_back(e.global_position)
	var hits: PackedInt32Array
	if hitbox_pool != null:
		# Pooled box, armed only for this swing frame: same reach and arc as
		# before, but the box lives in C++ and remembers who it already hit.
		hitbox_pool.arm(0, global_position, fwd, reach, 0.35, dmg, attack_heavy)
		hits = hitbox_pool.test(0, positions)
		hitbox_pool.disarm(0)
	else:
		hits = PackedInt32Array()
		for i in targets.size():
			var to_e: Vector3 = positions[i] - global_position
			to_e.y = 0
			if to_e.length() < reach and fwd.dot(to_e.normalized()) > 0.35:
				hits.push_back(i)
	var landed := false
	for i in hits:
		var back: bool = targets[i].has_method("is_behind") and targets[i].is_behind(global_position)
		targets[i].take_hit(dmg, global_position)
		if back:
			# A backstab reads as its own hit: blood-red sparks at the spine,
			# not the usual gold ones in front of the face.
			hit_sparks(targets[i].global_position + Vector3(0, 1.2, 0), Color(1.0, 0.28, 0.2))
		else:
			# A burning blade leaves embers on the steel, not gold in the face.
			hit_sparks(targets[i].global_position + Vector3(0, 1.0, 0),
				Color(1.0, 0.45, 0.12) if resin_lit() else Color(1.0, 0.8, 0.4))
		focus_target = targets[i]
		landed = true
	# Illusory walls answer the sword too: same reach and arc, but a blow on
	# stone is a thud that grants nothing — no focus, no bleed, no backstab.
	var thud := false
	for b in get_tree().get_nodes_in_group("breakables"):
		if not is_instance_valid(b) or not b.has_method("take_hit"):
			continue
		if b.has_method("is_open") and b.is_open():
			continue
		var to_b: Vector3 = b.global_position - global_position
		to_b.y = 0
		if to_b.length() < reach + 1.6 and fwd.dot(to_b.normalized()) > 0.15:
			b.take_hit(dmg, global_position)
			hit_sparks(to_b.normalized() * 1.1 + global_position + Vector3(0, 1.2, 0),
				Color(0.72, 0.55, 1.0))
			thud = true
	if thud and not landed and hitstop != null:
		hitstop.trigger(HITSTOP_HEAVY if attack_heavy else HITSTOP_LIGHT)
	if landed:
		_add_focus(sk("melee_focus_bonus", 0.0))
		_note_hit("sword")
	if landed and hitstop != null:
		hitstop.trigger(HITSTOP_HEAVY if attack_heavy else HITSTOP_LIGHT)

## Slash arcs come from the shared CombatFX node: a crescent that grows out of
## the weapon, never the old expanding ring the circle-shaped hitbox used.
func _swing_fx(color: Color) -> void:
	var fx: Node = get_parent().get("fx")
	if fx == null:
		return
	var yaw := model.rotation.y
	if weapon == 1:
		fx.thrust(weapon_tip.global_position, yaw, color)
	elif weapon == 2:
		fx.thrust(weapon_tip.global_position, yaw, color)
	else:
		fx.slash(weapon_tip.global_position, yaw, color, attack_heavy)

## Small spark burst where a hit landed, colour matched to the weapon.
func hit_sparks(pos: Vector3, color: Color) -> void:
	var fx: Node = get_parent().get("fx")
	if fx != null:
		fx.sparks(pos, color, 7)

func cast_fx(pos: Vector3, color: Color) -> void:
	var fx: Node = get_parent().get("fx")
	if fx != null:
		fx.cast(pos, color, true)

## Shader pre-warm: draw the slash material once at load, so the first swing
## does not compile a pipeline in front of the player.
func prewarm_fx() -> void:
	if lock_marker == null:
		_make_lock_marker()

func _emissive(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.emission_enabled = true
	m.emission = color
	m.emission_energy_multiplier = 2.5
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color.a = 0.6
	return m

## Muzzle flash: a cyan tip light plus four crossed quads, alive for 60 ms.
## Built once on the first shot, then only toggled visible — no allocation per shot.
func _muzzle_flash() -> void:
	if muzzle_light == null:
		muzzle_light = OmniLight3D.new()
		muzzle_light.light_color = Color(0.55, 0.88, 1.0)
		muzzle_light.light_energy = 3.2
		muzzle_light.omni_range = 4.0
		muzzle_light.shadow_enabled = false
		weapon_tip.add_child(muzzle_light)
		var mat := _emissive(Color(0.6, 0.9, 1.0))
		mat.emission_energy_multiplier = 5.0
		for i in 4:
			var q := MeshInstance3D.new()
			var pm := QuadMesh.new()
			pm.size = Vector2(0.22, 0.22)
			q.mesh = pm
			q.material_override = mat
			q.rotation.z = i * PI / 4.0
			weapon_tip.add_child(q)
			muzzle_flash_fx.append(q)
	muzzle_light.visible = true
	for q in muzzle_flash_fx:
		q.visible = true
	muzzle_t = 0.06

func _shoot(kind: String, dmg: float, speed: float, color: Color, pierce := 0, aim_yaw := 0.0, life := 3.0) -> void:
	var game := get_parent()
	var proj: Node3D = null
	if game != null and game.get("proj_pool") != null:
		proj = game.proj_pool.acquire()
		proj.pool = game.proj_pool
	if proj == null:
		proj = Area3D.new()
		proj.set_script(preload("res://scripts/projectile.gd"))
		game.add_child(proj)
	proj.setup(dmg, speed, color, "enemies", kind)
	proj.pierce = pierce
	proj.on_hit = _on_shot_hit
	var tip := weapon_tip.global_position
	tip.y = 1.3
	var target_dir := -model.global_transform.basis.z
	if locked_target != null and is_instance_valid(locked_target):
		target_dir = (locked_target.global_position + Vector3.UP - tip).normalized()
	if aim_yaw != 0.0:
		target_dir = target_dir.rotated(Vector3.UP, aim_yaw)
	proj.dir = target_dir.normalized()
	proj.life = life
	proj.shooter = self
	# start clear of the shooter's own capsule, otherwise the shot hits it at once
	proj.global_position = tip + proj.dir * 0.9

## A bolt or a fireball landed: focus returns and the tri-combat timer ticks.
func _on_shot_hit(kind: String, _pos: Vector3) -> void:
	if kind == "bolt":
		_last_shoot_at = now_s()
		_add_focus(sk("bolt_focus_bonus", 0.0))
		_note_hit("bolt")
	else:
		_add_focus(sk("spell_focus_bonus", 0.0))
		_note_hit("spell")

# ---------------------------------------------------------------- lock-on & damage

var lock_marker: Node3D
var lock_mat: StandardMaterial3D
var _step_t := 0.0
var blocked_at := 0

## Lock cue in the world: a small ring over the target's head, sized by its
## body height, that turns while the lock holds. The aiming circle itself is
## drawn on the HUD (scripts/lock_reticle.gd).
func _make_lock_marker() -> void:
	lock_marker = Node3D.new()
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(0.95, 0.75, 0.2, 0.9)
	lock_mat = m
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA

	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.32
	torus.outer_radius = 0.42
	ring.mesh = torus
	ring.material_override = m
	ring.rotation_degrees.x = 90
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lock_marker.add_child(ring)

	var host: Node = get_tree().current_scene if get_tree().current_scene != null else get_parent()
	host.add_child(lock_marker)
	lock_marker.visible = false

## A lock target is alive while it is still in the enemies group: a defeated
## knight is removed from it, but the node lives on for its death animation.
func _lock_target_alive(t: Node) -> bool:
	if not is_instance_valid(t) or t.is_queued_for_deletion():
		return false
	if not t.is_in_group("enemies"):
		return false
	if "state" in t and str(t.get("state")) == "dead":
		return false
	return true

func _toggle_lock_on() -> void:
	if lock_marker == null:
		_make_lock_marker()
	if locked_target != null and is_instance_valid(locked_target):
		locked_target = null
		lock_marker.visible = false
		return
	var best: Node3D = null
	var best_d := 26.0
	for e in get_tree().get_nodes_in_group("enemies"):
		var d: float = e.global_position.distance_to(global_position)
		if d < best_d:
			best_d = d
			best = e
	if best != null:
		# place it now: the next physics tick would otherwise draw the ring at
		# the world origin for one frame.
		locked_target = best
		var h := _lock_height()
		lock_marker.global_position = best.global_position + Vector3.UP * (h + 0.35)
		lock_marker.visible = true

func _process_camera(delta: float) -> void:
	var target: Node3D = locked_target if locked_target != null and is_instance_valid(locked_target) else null
	if motor != null:
		motor.update_camera(delta, target)
	else:
		cam_pivot.rotation.y = _cam_yaw
		cam_pivot.rotation.x = _cam_pitch

func take_hit(dmg: float, from: Vector3, attacker: Node = null) -> void:
	if state == "dead" or dead_immune:
		return
	if combat != null and combat.is_invulnerable():
		return
	_parry_tick()
	# Parry: a front blow caught in a fresh-guard window is turned aside whole
	# and leaves the attacker reeling for the riposte.
	if state == "move" and now_s() < _parry_open_until and _front_hit(from):
		_parried(attacker, from)
		return
	if now_s() < _ward_until:
		dmg *= 1.0 - sk("ward_reduction_bonus", 0.0)
	dmg *= Talismans.scale(ring, "damage_taken")
	# A blow that lands while the flask is up knocks it away: the charge is
	# already spent, so the heal never comes. That is the estus gamble.
	if state == "drink":
		interrupt_drink()
	# Guard: a front blow is soaked by the blade for stamina. If the bar cannot
	# pay, the guard breaks instead and the whole blow lands.
	var blocked := false
	if guarding and state == "move" and _front_hit(from):
		var cost := dmg * GUARD_STAMINA_PER_DMG
		if stamina > cost:
			_spend_stamina(cost)
			dmg *= GUARD_SCALE
			blocked = true
			_sfx("hit", 1.35, 0.7)
		else:
			_spend_stamina(stamina)
			_drop_guard()
			_guard_break_until = now_s() + GUARD_BREAK_TIME
			_sfx("hit_heavy", 0.72, 0.9)
			if motor != null:
				motor.add_shake(0.9)
	hp -= dmg
	hp = maxf(hp, 0.0)  # never display or store negative health
	# Fangs and rusted steel keep the wound open: a guard halves the buildup but
	# never stops it, so the crimson bar keeps climbing while you block.
	if attacker != null and attacker.has_method("bleed_power"):
		var bp := float(attacker.call("bleed_power"))
		if bp > 0.0:
			bleed_cut(bp * (BLEED_BLOCKED if blocked else 1.0))
	if not blocked and motor != null:
		motor.add_shake(0.5)
	if hp <= 0.0:
		_die()
		return
	var push := (global_position - from).normalized()
	var shove := 1.2 if blocked else 4.0
	velocity.x += push.x * shove
	velocity.z += push.z * shove
	if blocked:
		return
	_play("Hit_Chest", 0.05)
	# restore the movement animation once the hit flinch blend is done
	var tree := get_tree()
	tree.create_timer(0.35).timeout.connect(func() -> void:
		if state == "move":
			_play("Idle", 0.2))
	var tw := create_tween()
	model.position.y = 0.05
	tw.tween_property(model, "position:y", 0.02, 0.05)
	tw.tween_property(model, "position:y", 0.05, 0.1)

var shake := 0.0

func _sfx(key: String, pitch: float = 1.0, gain: float = 0.9) -> void:
	var a := get_tree().get_first_node_in_group("audio")
	if a != null and a.has_method("play"):
		a.play(key, pitch, gain)


func _die() -> void:
	_drop_guard()
	interrupt_drink()
	# The coat dies with you: no free seconds of fire on the run back.
	resin_until = -1.0
	if resin_light != null:
		resin_light.light_energy = 0.0
	clear_bleed()
	_sfx("death", 1.0)
	state = "dead"
	dead_immune = true
	collision_layer = 0
	_play("Death01", 0.1)
	died.emit()

## Back to the bonfire after death: full resources, standing, hittable again.
func revive(pos: Vector3) -> void:
	global_position = pos
	reset_physics_interpolation()  # no smoothing across the teleport
	velocity = Vector3.ZERO
	hp = max_hp
	stamina = max_stamina
	mana = max_mana
	clear_bleed()
	if combat != null:
		combat.focus = combat.max_focus
	estus = estus_max
	model.rotation = Vector3.ZERO
	dead_immune = false
	collision_layer = Layers.PLAYER
	state = "move"
	_play("Idle", 0.1)
