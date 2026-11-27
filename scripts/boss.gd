extends CharacterBody3D
## Boss: Morgoth, Herald of the Ash — 3 phases, telegraphed combos, fire waves.

signal engaged
signal defeated

const GRAVITY := 22.0

var max_hp := 600.0
var hp := max_hp
var poise := 90.0
var phase := 1
var state := "dormant"  # dormant, chase, windup, attack, recover, stagger, dead
var state_time := 0.0
var player: Node3D = null
var model: Node3D
var body_mat: StandardMaterial3D
var actor: Node3D = null
var attack_pattern := 0

func _ready() -> void:
	add_to_group("enemies")
	add_to_group("boss")
	collision_layer = 2
	collision_mask = 1
	var shape := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 1.1
	cap.height = 3.6
	shape.shape = cap
	shape.position.y = 1.8
	add_child(shape)

	model = Node3D.new()
	add_child(model)
	var vis := Node3D.new()
	vis.set_script(preload("res://scripts/actor_model.gd"))
	model.add_child(vis)
	vis.build(Color(0.55, 0.22, 0.18), 2.1)
	actor = vis
	body_mat = StandardMaterial3D.new()
	body_mat.albedo_color = Color(0.09, 0.07, 0.08)
	body_mat.roughness = 0.6
	body_mat.metallic = 0.2

	var crown := MeshInstance3D.new()
	var cm := BoxMesh.new()
	cm.size = Vector3(1.4, 0.35, 1.4)
	crown.mesh = cm
	crown.position.y = 3.7
	var crown_mat := StandardMaterial3D.new()
	crown_mat.albedo_color = Color(0.5, 0.15, 0.05)
	crown_mat.emission_enabled = true
	crown_mat.emission = Color(1.0, 0.3, 0.05)
	crown_mat.emission_energy_multiplier = 2.0
	crown.material_override = crown_mat
	model.add_child(crown)

	var aura := OmniLight3D.new()
	aura.light_color = Color(1.0, 0.35, 0.1)
	aura.omni_range = 8.0
	aura.light_energy = 1.2
	aura.position.y = 2.5
	add_child(aura)

func _physics_process(delta: float) -> void:
	if state == "dead":
		return
	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	if player == null:
		var players := get_tree().get_nodes_in_group("player")
		if players.size() > 0:
			player = players[0]
		return

	var to_p: Vector3 = player.global_position - global_position
	to_p.y = 0
	var dist := to_p.length()

	_update_anim()

	match state:
		"dormant":
			if dist < 26.0:
				state = "chase"
				engaged.emit()
		"chase":
			var speed := 3.0 + 0.8 * float(phase)
			if dist < 3.6:
				state = "windup"
				state_time = 0.6 / (0.6 + 0.2 * float(phase - 1))
				attack_pattern = randi() % 3
			else:
				var d := to_p.normalized()
				velocity.x = d.x * speed
				velocity.z = d.z * speed
		"windup":
			state_time -= delta
			velocity.x = 0
			velocity.z = 0
			body_mat.emission_enabled = true
			body_mat.emission = Color(0.7, 0.12, 0.03)
			body_mat.emission_energy_multiplier = 1.5 * (1.0 - state_time)
			if state_time <= 0.0:
				body_mat.emission_energy_multiplier = 0.0
				state = "attack"
				state_time = 0.35
				_do_attack()
		"attack":
			state_time -= delta
			if state_time <= 0.0:
				if attack_pattern == 2 and phase >= 2:
					state_time = 0.4
					attack_pattern = 1
					_fire_wave()
				else:
					state = "recover"
					state_time = 0.8 / float(phase)
		"recover":
			state_time -= delta
			if state_time <= 0.0:
				state = "chase"
		"stagger":
			state_time -= delta
			if state_time <= 0.0:
				state = "chase"

	if dist > 0.01:
		model.rotation.y = lerp_angle(model.rotation.y, atan2(to_p.x, to_p.z), 6.0 * delta)
	move_and_slide()

func _do_attack() -> void:
	if player == null or not is_instance_valid(player):
		return
	var dmg := 22.0 + 8.0 * float(phase - 1)
	if global_position.distance_to(player.global_position) < 5.2:
		player.take_hit(dmg, global_position)
	if attack_pattern == 0 and phase >= 2:
		_fire_wave()

func _fire_wave() -> void:
	var ring := MeshInstance3D.new()
	var mesh := TorusMesh.new()
	mesh.inner_radius = 2.4
	mesh.outer_radius = 3.0
	ring.mesh = mesh
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(1.0, 0.4, 0.1)
	m.emission_enabled = true
	m.emission = Color(1.0, 0.45, 0.1)
	m.emission_energy_multiplier = 3.0
	ring.material_override = m
	ring.global_position = global_position + Vector3.UP
	get_parent().add_child(ring)
	var tw := ring.create_tween()
	tw.tween_property(ring, "scale", Vector3.ONE * 5.0, 0.7)
	tw.parallel().tween_property(ring, "transparency", 1.0, 0.7)
	tw.tween_callback(ring.queue_free)
	if player != null and is_instance_valid(player):
		if player.global_position.distance_to(global_position) < 9.0 and player.global_position.distance_to(global_position) > 1.5:
			player.take_hit(18.0 + 6.0 * float(phase - 1), global_position)

func _update_anim() -> void:
	if actor == null:
		return
	var speed := Vector2(velocity.x, velocity.z).length()
	match state:
		"chase":
			actor.play("HumanArmature|Run" if speed > 1.5 else "HumanArmature|Walking", 0.2, 0.9)
		"windup", "attack", "recover":
			actor.play("HumanArmature|Run_swordAttack", 0.12, 0.85)
		"stagger":
			actor.play("HumanArmature|Roll", 0.08, 1.0)
		_:
			actor.play("HumanArmature|Idle", 0.25, 0.85)

func take_hit(dmg: float, from: Vector3) -> void:
	if state == "dead":
		return
	hp -= dmg
	poise -= dmg * 0.5
	var n := Label3D.new()
	n.set_script(preload("res://scripts/damage_number.gd"))
	get_parent().add_child(n)
	n.global_position = global_position + Vector3(0, 3.4, 0) + Vector3(randf_range(-0.4, 0.4), 0, randf_range(-0.4, 0.4))
	n.setup(dmg, dmg >= 36.0)
	var new_phase := 1
	if hp < max_hp * 0.66: new_phase = 2
	if hp < max_hp * 0.33: new_phase = 3
	if new_phase > phase:
		phase = new_phase
		body_mat.albedo_color = Color(0.2, 0.05, 0.03)
	var game := get_parent()
	if hp <= 0.0:
		state = "dead"
		collision_layer = 0
		remove_from_group("enemies")
		if game != null and game.has_method("add_souls"):
			game.add_souls(1000)
		defeated.emit()
		var tw := create_tween()
		tw.tween_property(model, "rotation_degrees:x", -90.0, 1.2)
	elif poise <= 0.0:
		poise = 90.0
		state = "stagger"
		state_time = 1.6
