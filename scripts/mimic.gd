extends CharacterBody3D
## Mimic: a chest in the desert that is not a chest. It sits sealed and
## breathes a little; walk up to it and the lid comes up on a mouth of teeth.
## Souls for the kill, and it never comes back once it is dead.

const CHEST := preload("res://assets/kaykit/chest.glb")

const WAKE_DIST := 3.6
const MAX_HP := 170.0
const BITE_DMG := 27.0
const BITE_RANGE := 2.7
const WINDUP := 0.48
const SNAP := 0.26
const RECOVER := 0.95
const CHASE_SPEED := 2.9
const LUNGE_SPEED := 7.6
const HOME_RANGE := 26.0
const LID_OPEN := -1.95
const LID_SHUT := 0.0
const BACKSTAB_MULT := 1.9
const RIPOSTE_MULT := 2.1
const RIPOSTE_WINDOW := 1.6
const PARRY_STUN := 1.1

var hp := MAX_HP
var state := "sealed"      # sealed, waking, chase, windup, snap, recover, stagger, dead
var state_time := 0.0
var parried_until := -100.0
var home := Vector3.ZERO
var player: Node3D
var model: Node3D
var lid: Node3D
var tongue: Node3D
var eyes: Array[Node3D] = []
var teeth: Array[Node3D] = []
var throat: MeshInstance3D

var knockback := Vector3.ZERO
var _t := 0.0
var _bob := 0.0
var _bit := false
var _death_tween: Tween

func _ready() -> void:
	add_to_group("breakables")
	collision_layer = Layers.ACTOR
	collision_mask = Layers.WORLD | Layers.PLAYER
	home = global_position
	player = get_tree().get_first_node_in_group("player")
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.55, 1.2, 1.35)
	shape.shape = box
	shape.position.y = 0.6
	add_child(shape)
	_build()

## ------------------------------------------------------------------ the shell

func _mat(color: Color, emissive := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.9
	if emissive > 0.0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = emissive
	return m

func _build() -> void:
	model = Node3D.new()
	model.name = "Model"
	add_child(model)
	var chest: Node3D = CHEST.instantiate()
	chest.name = "Shell"
	model.add_child(chest)
	lid = chest.get_node_or_null("chest/chest_lid")
	if lid == null:
		lid = chest.find_child("chest_lid", true, false)
	# The black throat just under the rim: invisible while the lid is shut.
	throat = MeshInstance3D.new()
	var plate := BoxMesh.new()
	plate.size = Vector3(1.5, 0.02, 1.2)
	throat.mesh = plate
	throat.material_override = _mat(Color(0.03, 0.01, 0.01))
	throat.position = Vector3(0, 0.62, 0.02)
	throat.visible = false
	model.add_child(throat)
	# Lower teeth stand on the rim; upper teeth hang from the lid so the two
	# rows close like a jaw when it snaps.
	var bone := _mat(Color(0.93, 0.89, 0.78), 0.15)
	for i in 9:
		var x := -0.66 + 0.165 * float(i)
		var low := _add_tooth(model, Vector3(x, 0.63, 0.55), bone, false)
		low.visible = false
		teeth.append(low)
		if lid != null:
			_add_tooth(lid, Vector3(x, 0.12, 1.06), bone, true)
	# Tongue: hinged on the front rim, lolling out once the lid is up.
	tongue = Node3D.new()
	tongue.name = "Tongue"
	tongue.position = Vector3(0, 0.62, 0.45)
	tongue.visible = false
	model.add_child(tongue)
	var meat := MeshInstance3D.new()
	var slab := BoxMesh.new()
	slab.size = Vector3(0.24, 0.05, 0.7)
	meat.mesh = slab
	meat.position = Vector3(0, 0, 0.34)
	meat.material_override = _mat(Color(0.55, 0.12, 0.17))
	tongue.add_child(meat)
	tongue.rotation.x = 0.55
	# Two embers where the eyes would be: dark until it wakes, then a warning.
	var eye_mat := _mat(Color(1.0, 0.62, 0.16), 2.4)
	for x in [-0.3, 0.3]:
		var eye := MeshInstance3D.new()
		var ball := SphereMesh.new()
		ball.radius = 0.045
		ball.height = 0.09
		eye.mesh = ball
		eye.material_override = eye_mat
		eye.position = Vector3(x, 0.7, 0.58)
		eye.visible = false
		model.add_child(eye)
		eyes.append(eye)

func _add_tooth(parent: Node3D, at: Vector3, mat: Material, down: bool) -> MeshInstance3D:
	var tooth := MeshInstance3D.new()
	var cone := CylinderMesh.new()
	cone.top_radius = 0.0
	cone.bottom_radius = 0.045
	cone.height = 0.16
	tooth.mesh = cone
	tooth.material_override = mat
	tooth.position = at
	tooth.rotation.x = PI if down else 0.0
	parent.add_child(tooth)
	return tooth

## --------------------------------------------------------------- the fight

func _physics_process(delta: float) -> void:
	_t += delta
	if state == "dead":
		return
	if player == null or not is_instance_valid(player):
		player = get_tree().get_first_node_in_group("player")
	if player == null:
		return
	var to_player := player.global_position - global_position
	var dy := to_player.y
	to_player.y = 0.0
	var dist := to_player.length()
	var reachable := dy > -2.0 and dy < 1.8
	state_time -= delta

	match state:
		"sealed":
			# A slow breath: the lid lifts a hair and settles, just enough that
			# a careful eye can tell the chest is alive.
			if lid != null:
				lid.rotation.x = LID_SHUT + sin(_t * 1.7) * 0.014
			if dist < WAKE_DIST and reachable:
				_wake()
		"waking":
			if state_time <= 0.0:
				_enter("chase")
		"chase":
			_face(to_player, delta)
			if dist > HOME_RANGE + 6.0:
				velocity.x = 0.0
				velocity.z = 0.0
			elif dist > BITE_RANGE * 0.8:
				var dir := to_player.normalized()
				velocity.x = dir.x * CHASE_SPEED
				velocity.z = dir.z * CHASE_SPEED
				_bob += delta * 7.0
			else:
				velocity.x = 0.0
				velocity.z = 0.0
			if dist < BITE_RANGE + 0.5 and reachable:
				_enter("windup")
		"windup":
			velocity.x = 0.0
			velocity.z = 0.0
			_face(to_player, delta * 0.5)
			if lid != null:
				# The jaw opens wide and quivers before the bite: the tell.
				lid.rotation.x = LID_OPEN + sin(_t * 46.0) * 0.06
			if tongue != null:
				tongue.rotation.x = 0.28 + sin(_t * 30.0) * 0.1
			if state_time <= 0.0:
				_bit = false
				_lunge_dir = to_player.normalized()
				_enter("snap")
		"snap":
			var dir := _lunge_dir
			velocity.x = dir.x * LUNGE_SPEED
			velocity.z = dir.z * LUNGE_SPEED
			if not _bit and dist < BITE_RANGE and reachable:
				_bite()
			if state_time <= 0.0:
				_enter("recover")
		"recover":
			velocity.x = move_toward(velocity.x, 0.0, 18.0 * delta)
			velocity.z = move_toward(velocity.z, 0.0, 18.0 * delta)
			if tongue != null:
				tongue.rotation.x = lerp_angle(tongue.rotation.x, 0.42, delta * 6.0)
			if state_time <= 0.0:
				_enter("chase")
		"stagger":
			velocity.x = move_toward(velocity.x, 0.0, 20.0 * delta)
			velocity.z = move_toward(velocity.z, 0.0, 20.0 * delta)
			if lid != null:
				lid.rotation.x = lerp_angle(lid.rotation.x, LID_OPEN * 0.4, delta * 10.0)
			if state_time <= 0.0:
				_enter("chase")

	knockback = knockback.move_toward(Vector3.ZERO, 14.0 * delta)
	velocity += knockback
	if not is_on_floor():
		velocity.y -= 22.0 * delta
	else:
		velocity.y = 0.0
	move_and_slide()
	_animate(delta)

var _lunge_dir := Vector3.FORWARD

func _enter(next: String) -> void:
	state = next
	match next:
		"waking":
			state_time = 0.55
		"chase":
			state_time = 0.0
		"windup":
			state_time = WINDUP
		"snap":
			state_time = SNAP
		"recover":
			state_time = RECOVER
		"stagger":
			state_time = PARRY_STUN

func _animate(delta: float) -> void:
	if model == null:
		return
	# A hopping chest: the body rises on the ball of the lid and lands again.
	var hop := 0.0
	if state == "chase" and Vector2(velocity.x, velocity.z).length() > 0.4:
		hop = absf(sin(_bob)) * 0.22
	model.position.y = lerpf(model.position.y, hop, minf(1.0, delta * 18.0))
	model.rotation.z = lerpf(model.rotation.z, sin(_bob) * 0.05, minf(1.0, delta * 10.0))
	if state == "recover" and lid != null:
		lid.rotation.x = lerp_angle(lid.rotation.x, LID_OPEN * 0.75, delta * 7.0)

func _face(dir_to: Vector3, delta: float) -> void:
	if dir_to.length_squared() < 0.01:
		return
	var want := atan2(dir_to.x, dir_to.z)
	rotation.y = lerp_angle(rotation.y, want, minf(1.0, delta * 7.0))

func _wake() -> void:
	_enter("waking")
	add_to_group("enemies")
	for e in eyes:
		e.visible = true
	if lid != null:
		var tw := create_tween()
		tw.tween_property(lid, "rotation:x", LID_OPEN, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if tongue != null:
		tongue.rotation.x = 0.5
		tongue.visible = true
	throat.visible = true
	for tooth in teeth:
		tooth.visible = true
	_sfx("hit_heavy", 0.55)
	var game := _game()
	if game != null and game.has_method("_toast_line"):
		game.call("_toast_line", "الصندوق تحرّك — ليس كنزًا")

func _bite() -> void:
	_bit = true
	if player.has_method("take_hit"):
		player.call("take_hit", BITE_DMG, global_position, self)
	if lid != null:
		var tw := create_tween()
		tw.tween_property(lid, "rotation:x", LID_OPEN * 0.35, 0.06)
		tw.tween_property(lid, "rotation:x", LID_OPEN, 0.18)
	_sfx("hit_heavy", randf_range(0.62, 0.72))

func bleed_power() -> float:
	return 0.0 if state == "sealed" else 22.0

func is_open() -> bool:
	return state == "dead"

func is_behind(from: Vector3) -> bool:
	if model == null:
		return false
	var fwd: Vector3 = model.global_transform.basis.z
	fwd.y = 0.0
	var to_src: Vector3 = from - global_position
	to_src.y = 0.0
	if fwd.length_squared() < 0.0001 or to_src.length_squared() < 0.0001:
		return false
	return fwd.normalized().dot(to_src.normalized()) < -0.35

func take_hit(dmg: float, from: Vector3) -> void:
	if state == "dead":
		return
	if state == "sealed":
		_wake()
	var now := Time.get_ticks_msec() / 1000.0
	if now < parried_until:
		dmg *= RIPOSTE_MULT
		parried_until = -100.0
	elif is_behind(from):
		dmg *= BACKSTAB_MULT
	hp -= dmg
	knockback = (global_position - from).normalized() * 2.2
	knockback.y = 0.0
	_spawn_damage(dmg, dmg >= 36.0)
	if hp <= 0.0:
		_die()

func on_parried(from: Vector3) -> void:
	if state == "dead":
		return
	_enter("stagger")
	parried_until = Time.get_ticks_msec() / 1000.0 + RIPOSTE_WINDOW
	knockback = (global_position - from).normalized() * 3.0
	knockback.y = 0.0
	_sfx("hit_heavy", 0.6)

## ---------------------------------------------------------------- the loot

func _die() -> void:
	state = "dead"
	collision_layer = 0
	remove_from_group("enemies")
	remove_from_group("breakables")
	velocity = Vector3.ZERO
	for e in eyes:
		e.visible = false
	if tongue != null:
		tongue.rotation.x = 0.9
	if lid != null:
		var tw := create_tween()
		tw.tween_property(lid, "rotation:x", -2.3, 0.3)
	_sfx("death", 0.7)
	var game := _game()
	if game != null:
		if game.has_method("spawn_debris"):
			game.call("spawn_debris", global_position + Vector3(0, 0.6, 0), 8)
		if game.has_method("add_souls"):
			game.call("add_souls", 480)
		if game.has_method("grant_shard"):
			game.call("grant_shard", 3)
		if game.has_method("_toast_line"):
			game.call("_toast_line", "كان الصندوق وحشًا — 480 روح و3 شظايا عظم")
		game.set("mimic_dead", true)
		if game.has_method("save_run"):
			game.call("save_run")
	if _death_tween != null and _death_tween.is_valid():
		_death_tween.kill()
	_death_tween = create_tween()
	_death_tween.tween_interval(0.4)
	_death_tween.tween_property(model, "position:y", -0.35, 1.2)
	_death_tween.tween_callback(queue_free)

func _spawn_damage(amount: float, heavy: bool) -> void:
	var game := _game()
	_sfx("hit_heavy" if heavy else "hit", randf_range(0.9, 1.05))
	if game != null and game.get("hit_ledger") != null:
		game.get("hit_ledger").record(self, amount, heavy)
	elif game != null and game.has_method("show_damage"):
		game.call("show_damage", global_position + Vector3(0, 1.5, 0), amount, heavy)

func _sfx(key: String, pitch := 1.0) -> void:
	var a := get_tree().get_first_node_in_group("audio")
	if a != null and a.has_method("play"):
		a.call("play", key, pitch, 0.9)

func _game() -> Node:
	var n := get_parent()
	while n != null and not n.has_method("add_souls"):
		n = n.get_parent()
	return n
