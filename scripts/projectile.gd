extends Area3D
## Projectile: arrows and fireballs. Flies straight, hits the first target.

var dir := Vector3.FORWARD
var speed := 30.0
var dmg := 30.0
var target_group := "enemies"
var kind := "arrow"
var life := 3.0

func setup(d: float, s: float, color: Color, group: String, k: String) -> void:
	dmg = d
	speed = s
	target_group = group
	kind = k

	var shape := CollisionShape3D.new()
	var sph := SphereShape3D.new()
	sph.radius = 0.3
	shape.shape = sph
	add_child(shape)

	var mi := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 0.12 if kind == "arrow" else 0.28
	mesh.height = mesh.radius * 2.0
	mi.mesh = mesh
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.emission_enabled = true
	m.emission = color
	m.emission_energy_multiplier = 2.0
	mi.material_override = m
	add_child(mi)

	collision_layer = 0
	collision_mask = 1 | 2
	body_entered.connect(_on_body)

func _physics_process(delta: float) -> void:
	global_position += dir * speed * delta
	life -= delta
	if life <= 0.0:
		queue_free()

func _on_body(body: Node3D) -> void:
	if body.has_method("take_hit") and (body.is_in_group(target_group) or body.is_in_group("player") == false):
		if body.is_in_group("enemies") and target_group == "enemies":
			body.take_hit(dmg, global_position - dir)
		elif body.is_in_group("player"):
			body.take_hit(dmg, global_position - dir)
	_impact()
	queue_free()

func _impact() -> void:
	var sparks := CPUParticles3D.new()
	sparks.one_shot = true
	sparks.emitting = true
	sparks.amount = 12
	sparks.lifetime = 0.4
	sparks.explosiveness = 1.0
	sparks.direction = Vector3.UP
	sparks.spread = 180.0
	sparks.initial_velocity_min = 3.0
	sparks.initial_velocity_max = 6.0
	var col := Gradient.new()
	col.set_color(0, Color(1.0, 0.6, 0.2) if kind == "fireball" else Color(0.8, 0.8, 0.8))
	col.set_color(1, Color(0.2, 0.1, 0.05))
	sparks.color_ramp = col
	get_parent().add_child(sparks)
	sparks.global_position = global_position
	get_tree().create_timer(1.0).timeout.connect(sparks.queue_free)
