extends CharacterBody3D
## Souls-like enemy: patrol, chase, telegraphed windup, attack, recover, stagger.

signal engaged
signal defeated

const GRAVITY := 22.0
const CHASE_SPEED := 3.4
const ATTACK_RANGE := 2.2
const SIGHT_RANGE := 20.0
## A blow into the back the knight has turned away from lands 90% harder and
## always breaks poise. BACKSTAB_DOT is the cosine of the last 20° behind each
## shoulder — everything further back is fair game.
const BACKSTAB_MULT := 1.9
const BACKSTAB_DOT := -0.34
const BACKSTAB_STUN := 1.1

## Riposte: a body left reeling by a parry takes a punishing blow. RIPOSTE_MULT
## applies to the next hit inside RIPOSTE_WINDOW; the window is the reward.
const RIPOSTE_MULT := 2.4
const RIPOSTE_WINDOW := 2.1
const PARRY_STUN := 1.9

## Sorcery. The lich is the one body that casts: it holds its distance, winds
## up a soul bolt for CAST_WINDUP and throws it. Inside CAST_NEAR it backs off
## instead of swinging, so closing the gap is the answer to it.
const CASTERS := ["lich"]
const CAST_NEAR := 4.5
const CAST_FAR := 17.0
const CAST_WINDUP := 0.85
const CAST_RECOVER := 0.75
const CAST_COOLDOWN := 3.2
const CAST_SPEED := 13.5

const Bestiary := preload("res://scripts/bestiary.gd")

## What each species adds to the player's bleed bar with a landing blow. Only
## teeth and rusted steel draw blood; the lich and sorcery paths leave none.
const BLEED_POWER := {
	"skeleton": 19.0, "minion": 12.0, "croc": 15.0, "cobra": 17.0,
	"spider": 11.0, "hornet": 9.0, "rat": 7.0, "bat": 7.0,
	"raven": 6.0, "wolf": 9.0, "fox": 6.0, "boar": 8.0,
	"bear": 14.0, "tiger": 15.0, "crab": 10.0, "mantis": 12.0,
}

var species := ""
var elite := false

## Bleed per landing blow; elites cut deeper. 0 for anything without teeth.
func bleed_power() -> float:
	if not BLEED_POWER.has(species):
		return 0.0
	return float(BLEED_POWER[species]) * (1.45 if elite else 1.0)
var height := 1.7
var chase_speed := CHASE_SPEED
var shape_node: CollisionShape3D
var max_hp := 70.0
var hp := max_hp
var poise_max := 30.0
var core: Node
var damage := 14.0
var soul_value := 30
var state := "idle"  # idle, chase, windup, attack, recover, stagger, dead
var state_time := 0.0
## Set when the player parries this body: hits inside it land RIPOSTE_MULT.
var parried_until := -100.0
var player: Node3D = null
var model: Node3D
var actor: Node3D = null
var body_mat: StandardMaterial3D
## Seconds left before the lich may cast again.
var cast_cd := 0.0
var _cast_orb: MeshInstance3D = null

## Only the lich carries sorcery; everything else swings steel.
func is_caster() -> bool:
	return species in CASTERS

func _ready() -> void:
	var blob := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 0.4
	disc.bottom_radius = 0.4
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
	add_to_group("enemies")
	if ClassDB.class_exists("CombatCore"):
		core = ClassDB.instantiate("CombatCore")
		core.name = "CombatCore"
		add_child(core)
		core.reset(poise_max)
	collision_layer = Layers.ACTOR
	collision_mask = Layers.WORLD | Layers.PLAYER
	shape_node = CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.45
	cap.height = 1.7
	shape_node.shape = cap
	shape_node.position.y = 0.9
	add_child(shape_node)

	model = Node3D.new()
	add_child(model)
	_build_model()
	body_mat = StandardMaterial3D.new()
	body_mat.albedo_color = Color(0.18, 0.15, 0.13)
	body_mat.roughness = 0.85

## Swap the creature a pooled enemy wears. The pool prewarms bodies before any
## spawn point exists, so this rebuilds the visual (once, not per frame).
func set_species(kind: String) -> void:
	if kind == species:
		return
	species = kind
	if is_inside_tree() and model != null:
		_build_model()

## Field boss variant: bigger, tougher, hits harder. Forces a rebuild because a
## pooled body may already wear the same creature at normal strength.
func set_elite(value: bool) -> void:
	if value == elite:
		return
	elite = value
	if is_inside_tree() and model != null:
		_build_model()

func _build_model() -> void:
	for c in model.get_children():
		c.queue_free()
	actor = null
	if species != "" and Bestiary.has(species):
		var st := Bestiary.stats(species)
		var vis := Node3D.new()
		vis.set_script(preload("res://scripts/monster_model.gd"))
		model.add_child(vis)
		vis.build_from(String(st.get("dir", Bestiary.DIR)) + str(st["file"]), float(st["height"]))
		actor = vis
		height = float(st["height"])
		max_hp = float(st["hp"])
		hp = max_hp
		damage = float(st["dmg"])
		chase_speed = float(st["speed"])
		soul_value = int(round(float(st["hp"]) * 0.45))
		if elite:
			# Souls-style field boss: the same creature, much meaner.
			max_hp *= 3.2
			damage *= 1.75
			chase_speed *= 1.18
			height *= 1.22
			soul_value = int(round(float(soul_value) * 4.0))
		hp = max_hp
		var c2 := CapsuleShape3D.new()
		c2.radius = clampf(height * 0.28, 0.3, 1.6)
		c2.height = maxf(0.8, height)
		shape_node.shape = c2
		shape_node.position.y = height * 0.5
		_cast_orb = null
		if is_caster():
			# A violet spark gathered at the staff hand; invisible until a cast
			# begins, so an idle lich costs nothing to draw.
			var orb := MeshInstance3D.new()
			var osm := SphereMesh.new()
			osm.radius = 0.16
			osm.height = 0.32
			orb.mesh = osm
			orb.material_override = _glow(Color(0.62, 0.42, 1.0))
			orb.position = Vector3(0.22, height * 0.72, 0.32)
			orb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			orb.visible = false
			model.add_child(orb)
			_cast_orb = orb
		return
	var vis := Node3D.new()
	vis.set_script(preload("res://scripts/actor_model.gd"))
	vis.position.y = 0.0
	model.add_child(vis)
	vis.build(Color.WHITE, 1.0)
	actor = vis
	height = 1.7
	var eyes := MeshInstance3D.new()
	var em := SphereMesh.new()
	em.radius = 0.06
	em.height = 0.12
	eyes.mesh = em
	eyes.position = Vector3(0, 1.7, 0.3)
	eyes.material_override = _glow(Color(1.0, 0.25, 0.1))
	model.add_child(eyes)
	body_mat = StandardMaterial3D.new()
	body_mat.albedo_color = Color(0.18, 0.15, 0.13)
	body_mat.roughness = 0.85

func _glow(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = 3.0
	m.albedo_color = c
	return m

## Distance LOD: a far actor parks its AnimationPlayer, so its skeleton (bones
## and the secondary motion that rides on them) is not evaluated at all until
## the player walks back inside the near band.
var anim_lod: Node = null
var _ap_on := true

func _update_lod(dist: float, delta: float) -> bool:
	if anim_lod == null:
		if not ClassDB.class_exists("AnimationLod"):
			return true
		anim_lod = ClassDB.instantiate("AnimationLod")
		# Near: every tick. Middle: every second tick (half the animation work).
		# Far: skeleton parked, the animation player stops running entirely.
		anim_lod.configure(12.0, 30.0, 22.0)
		add_child(anim_lod)
	var mode: int = anim_lod.advance(dist)
	var want := mode == 0
	var ap = actor.get("ap") if actor != null else null
	if ap != null and _ap_on != want:
		_ap_on = want
		ap.process_mode = Node.PROCESS_MODE_INHERIT if want else Node.PROCESS_MODE_DISABLED
	return mode != 2

func _physics_process(delta: float) -> void:
	if state == "dead":
		return
	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	# The open world only streams terrain near the player, so a far-away enemy
	# stands on nothing and sinks for as long as nobody is close. Snap it back
	# to its spawn point instead of letting it disappear under the map.
	if global_position.y < home.y - 2.0:
		global_position = home + Vector3.UP * 0.2
		velocity = Vector3.ZERO
	# An idle enemy far from the player skips its brain for this frame: the
	# cheapest frame win on a phone with ~40 bodies in the open world.
	if state == "idle" and player != null and global_position.distance_to(player.global_position) > 34.0:
		return
	if player == null:
		var players := get_tree().get_nodes_in_group("player")
		if players.size() > 0:
			player = players[0]
		return

	var to_p: Vector3 = player.global_position - global_position
	to_p.y = 0
	var dist := to_p.length()
	var moving := false
	if cast_cd > 0.0:
		cast_cd -= delta
	if _update_lod(dist, delta):
		_update_anim()
	match state:
		"idle":
			if dist < SIGHT_RANGE:
				if not _awoken and actor != null and actor.has_method("has_clip") and actor.has_clip("spawn"):
					# Skeletons push themselves up off the floor the first time
					# they notice you instead of snapping straight into a chase.
					_awoken = true
					state = "awaken"
					state_time = 0.9
				else:
					state = "chase"
		"awaken":
			state_time -= delta
			velocity.x = 0
			velocity.z = 0
			if state_time <= 0.0:
				state = "chase"
		"chase":
			if is_caster() and cast_cd <= 0.0 and dist < CAST_FAR and dist > CAST_NEAR and _has_los():
				state = "cast_windup"
				state_time = CAST_WINDUP
				cast_cd = CAST_COOLDOWN
			elif dist < ATTACK_RANGE:
				# Staff at arm's length: even the caster swings when cornered.
				state = "windup"
				_swing += 1
				state_time = 0.7
			elif is_caster() and dist <= CAST_NEAR:
				# Give ground rather than trade blows at staff-and-a-half.
				var away := -to_p.normalized() if dist > 0.05 else Vector3.ZERO
				velocity.x = away.x * chase_speed * 0.8
				velocity.z = away.z * chase_speed * 0.8
				moving = true
			elif dist < SIGHT_RANGE:
				var d := to_p.normalized()
				velocity.x = d.x * chase_speed
				velocity.z = d.z * chase_speed
				moving = true
			else:
				velocity.x = move_toward(velocity.x, 0, 10 * delta)
				velocity.z = move_toward(velocity.z, 0, 10 * delta)
		"cast_windup":
			# Feet planted, orb swelling: the tell the bolt is coming.
			state_time -= delta
			velocity.x = 0
			velocity.z = 0
			var t := 1.0 - clampf(state_time / CAST_WINDUP, 0.0, 1.0)
			if _cast_orb != null:
				_cast_orb.visible = true
				_cast_orb.scale = Vector3.ONE * (0.4 + 1.6 * t)
				var om := _cast_orb.material_override as StandardMaterial3D
				if om != null:
					om.emission_energy_multiplier = 2.0 + 7.0 * t
			if state_time <= 0.0:
				_fire_bolt()
				state = "cast_recover"
				state_time = CAST_RECOVER
		"windup":
			state_time -= delta
			velocity.x = 0
			velocity.z = 0
			body_mat.emission_enabled = true
			body_mat.emission = Color(0.6, 0.1, 0.05)
			body_mat.emission_energy_multiplier = 0.6 + 1.4 * (1.0 - state_time / 0.7)
			model.scale = Vector3.ONE * (1.0 + 0.08 * (1.0 - state_time / 0.7))
			if state_time <= 0.0:
				body_mat.emission_energy_multiplier = 0.0
				model.scale = Vector3.ONE
				state = "attack"
				state_time = 0.25
				_try_hit_player()
		"attack":
			state_time -= delta
			if state_time <= 0.0:
				state = "recover"
				state_time = 0.9
		"cast_recover":
			state_time -= delta
			if _cast_orb != null:
				_cast_orb.visible = false
				var om2 := _cast_orb.material_override as StandardMaterial3D
				if om2 != null:
					om2.emission_energy_multiplier = 2.0
			if state_time <= 0.0:
				state = "chase"
		"recover":
			state_time -= delta
			if state_time <= 0.0:
				state = "chase"
		"stagger":
			state_time -= delta
			body_mat.emission_enabled = true
			body_mat.emission = Color(1.0, 0.8, 0.3)
			body_mat.emission_energy_multiplier = maxf(0.0, state_time)
			if state_time <= 0.0:
				body_mat.emission_energy_multiplier = 0.0
				state = "chase"

	if to_p.length() > 0.01 and state != "dead" and not _committed():
		model.rotation.y = lerp_angle(model.rotation.y, atan2(to_p.x, to_p.z), 8.0 * delta)
	if not moving:
		velocity.x = move_toward(velocity.x, 0, 20 * delta)
		velocity.z = move_toward(velocity.z, 0, 20 * delta)
	velocity += knockback
	knockback = knockback.move_toward(Vector3.ZERO, 18.0 * delta)
	move_and_slide()

func _try_hit_player() -> void:
	if player == null or not is_instance_valid(player):
		return
	var to_p: Vector3 = player.global_position - global_position
	to_p.y = 0.0
	if to_p.length() < ATTACK_RANGE + 0.6:
		# The swing covers the arc the knight was facing when it committed, so a
		# roll behind the shoulders leaves the blade in empty air — that miss is
		# the opening the backstab is built on.
		var fwd: Vector3 = model.global_transform.basis.z
		fwd.y = 0.0
		var faces: bool = to_p.length() < 0.05 or fwd.normalized().dot(to_p.normalized()) > -0.15
		if faces and player.has_method("take_hit"):
			player.take_hit(damage, global_position, self)

## Line of sight for a cast: the maze is walls, and a bolt loosed into stone is
## a wasted windup the player learns nothing from.
func _has_los() -> bool:
	if player == null:
		return false
	var space := get_world_3d().direct_space_state
	if space == null:
		return true
	var a := global_position + Vector3.UP * 1.35
	var b: Vector3 = player.global_position + Vector3.UP * 0.9
	var q := PhysicsRayQueryParameters3D.create(a, b, Layers.WORLD)
	q.collide_with_areas = false
	q.collide_with_bodies = true
	return space.intersect_ray(q).is_empty()

## Looses the soul bolt. Aim is taken at the moment of release, so a roll or a
## step sideways during the 0.85 s channel makes it miss.
func _fire_bolt() -> void:
	if player == null:
		return
	var g := _game()
	if g == null or not g.has_method("enemy_bolt"):
		return
	var from := global_position + Vector3.UP * 1.35
	var aim: Vector3 = player.global_position + Vector3.UP * 0.7
	g.enemy_bolt(from, aim, damage * 1.15, CAST_SPEED, self)
	_sfx("whoosh", 0.7)

## A committed swing (or a stagger) locks the body's facing: that is the beat
## the player rolls through to get behind the shoulders for a backstab.
func _committed() -> bool:
	return state in ["awaken", "windup", "attack", "recover", "stagger", "cast_windup", "cast_recover"]

## True when the attacker stands behind the last direction this body faced.
## Enemy rigs front +Z (their yaw is atan2(x, z) toward the player), so the
## dot of the model basis and the direction to the attacker does the test.
func is_behind(from: Vector3) -> bool:
	if state == "dead" or model == null:
		return false
	var fwd: Vector3 = model.global_transform.basis.z
	fwd.y = 0.0
	var to_src: Vector3 = from - global_position
	to_src.y = 0.0
	if fwd.length_squared() < 0.0001 or to_src.length_squared() < 0.0001:
		return false
	return fwd.normalized().dot(to_src.normalized()) < BACKSTAB_DOT

func take_hit(dmg: float, from: Vector3) -> void:
	if state == "dead":
		return
	var riposte := Time.get_ticks_msec() / 1000.0 < parried_until
	if riposte:
		dmg *= RIPOSTE_MULT
		parried_until = -100.0
	var backstab := is_behind(from)
	if backstab:
		dmg *= BACKSTAB_MULT
	var broke := false
	if core != null:
		hp -= dmg * core.damage_multiplier()
		broke = core.apply_hit(dmg, dmg, false)
	else:
		hp -= dmg
	knockback = (global_position - from).normalized() * 2.5
	var dealt: float = dmg * (core.damage_multiplier() if core != null else 1.0)
	if backstab or riposte:
		_sfx("hit_heavy", randf_range(0.72, 0.84))
	_spawn_damage(dealt, backstab or riposte or dmg >= 36.0)
	if hp <= 0.0:
		_die()
	elif riposte:
		state = "stagger"
		state_time = maxf(state_time, BACKSTAB_STUN)
	elif backstab:
		# The point lands where there is no shield: poise is gone outright.
		state = "stagger"
		state_time = maxf(state_time, BACKSTAB_STUN)
	elif broke:
		state = "stagger"
		state_time = core.get_stun_left()

## The player turned a blow aside: the body reels for PARRY_STUN and the next
## hit inside RIPOSTE_WINDOW is a riposte.
func on_parried(from: Vector3) -> void:
	if state == "dead":
		return
	state = "stagger"
	state_time = maxf(state_time, PARRY_STUN)
	parried_until = Time.get_ticks_msec() / 1000.0 + RIPOSTE_WINDOW
	knockback = (global_position - from).normalized() * 3.0
	_sfx("hit_heavy", 0.68)

var knockback := Vector3.ZERO
var home := Vector3.ZERO
var death_tween: Tween

const ATTACK_CLIPS := ["attack", "attack_alt", "attack_thrust"]
var _swing := 0
var _awoken := false

func _update_anim() -> void:
	if actor == null:
		return
	var speed := Vector2(velocity.x, velocity.z).length()
	match state:
		"awaken":
			actor.play("spawn", 0.15, 1.0)
		"chase":
			actor.play("run" if speed > 1.5 else "walk", 0.2, 1.15)
		"windup", "attack", "recover":
			# The swing clip is chosen once per attack, so a three-hit combo
			# alternates chop / diagonal slice / stab instead of the same swing.
			actor.play(ATTACK_CLIPS[_swing % ATTACK_CLIPS.size()], 0.12, 1.0)
		"cast_windup", "cast_recover":
			# The lich's only gesture clip is its cast; play it slow so the
			# windup reads as a channel you can run out of.
			actor.play("attack", 0.12, 0.62)
		"stagger":
			actor.play("hurt", 0.08, 1.2, true)
		"dead":
			actor.play("death", 0.1, 1.0, true)
		_:
			actor.play("idle", 0.25, 1.0)

## Hits go into the C++ ledger as plain structs; the game merges them per
## target and shows one pooled number a frame instead of one node per hit.
func _sfx(key: String, pitch: float = 1.0) -> void:
	var a := get_tree().get_first_node_in_group("audio")
	if a != null and a.has_method("play"):
		a.play(key, pitch, 0.9)


func _spawn_damage(amount: float, heavy: bool) -> void:
	var game := _game()
	_sfx("hit_heavy" if heavy else "hit", randf_range(0.94, 1.06))
	if game != null and game.hit_ledger != null:
		game.hit_ledger.record(self, amount, heavy)
	elif game != null and game.has_method("show_damage"):
		game.show_damage(global_position + Vector3(0, 1.9, 0), amount, heavy)

func _game() -> Node:
	var n := get_parent()
	while n != null and not n.has_method("add_souls"):
		n = n.get_parent()
	return n

func _die() -> void:
	state = "dead"
	if actor != null:
		actor.play("death", 0.1, 1.0, true)
	collision_layer = 0
	remove_from_group("enemies")
	defeated.emit()
	var game := _game()
	if has_meta("lich") and game != null and game.quests != null:
		game.quests.on_lich()
	if game != null and game.has_method("add_souls"):
		game.add_souls(soul_value)
	# Bone shards for the forge: a little under half the skeletons leave one,
	# two from an elite. The fire brings them back, so the blade can be worked.
	if game != null and game.has_method("grant_shard") and randf() < (0.8 if elite else 0.45):
		game.grant_shard(2 if elite else 1)
	if game != null and game.has_method("spawn_debris"):
		game.spawn_debris(global_position, 3)
	if death_tween != null and death_tween.is_valid():
		death_tween.kill()
	death_tween = create_tween()
	if actor != null and actor.has_method("has_clip") and actor.has_clip("death"):
		# The rig already falls over in its own Death clip; rotating the whole
		# body on top of that used to bury the corpse through the floor.
		death_tween.tween_interval(1.3)
		death_tween.tween_property(model, "position:y", model.position.y - 0.5, 1.6)
	else:
		death_tween.tween_property(model, "rotation_degrees:x", -90.0, 0.6)
		death_tween.tween_interval(2.0)
	death_tween.tween_method(_set_transparency, 0.0, 1.0, 1.5)
	death_tween.tween_callback(_finish_death)

func _set_transparency(t: float) -> void:
	if model == null:
		return
	for m in model.find_children("*", "MeshInstance3D", true, false):
		m.transparency = t

func _finish_death() -> void:
	var game := _game()
	if game != null and game.has_method("release_enemy"):
		game.release_enemy(self)
	else:
		queue_free()

## Called by the C++ NodePool before the enemy is parked.
func on_pool_release() -> void:
	if death_tween != null and death_tween.is_valid():
		death_tween.kill()
	state = "dead"
	# A parked enemy still sits in the tree, so without this every lock-on and
	# nearest-target scan could pick a hidden body waiting at its home spot.
	remove_from_group("enemies")

## Called by the C++ NodePool when the enemy is reused.
func on_pool_acquire() -> void:
	hp = max_hp
	state = "idle"
	state_time = 0.0
	_swing = 0
	velocity = Vector3.ZERO
	knockback = Vector3.ZERO
	player = null
	global_position = home
	if model != null:
		model.rotation_degrees = Vector3.ZERO
		model.scale = Vector3.ONE
		_set_transparency(0.0)
	if body_mat != null:
		body_mat.emission_enabled = false
	if core != null:
		core.reset(poise_max)
	if actor != null:
		actor.play("idle", 0.1)
	if not is_in_group("enemies"):
		add_to_group("enemies")
	collision_layer = Layers.ACTOR
