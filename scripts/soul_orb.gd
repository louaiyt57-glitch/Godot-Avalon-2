extends Area3D
## Soul orb: the souls the player carried when they died, left at the death
## spot. One recovery: walk into it and the pile is yours again.

var amount := 0
var _t := 0.0
var _orb: MeshInstance3D

func _ready() -> void:
	add_to_group("soul_orbs")
	monitoring = true
	monitorable = true
	collision_layer = 0
	collision_mask = Layers.PLAYER  # the player's layer only
	var shape := CollisionShape3D.new()
	var s := SphereShape3D.new()
	s.radius = 1.4
	shape.shape = s
	add_child(shape)

	_orb = MeshInstance3D.new()
	var m := SphereMesh.new()
	m.radius = 0.28
	m.height = 0.56
	_orb.mesh = m
	_orb.position.y = 0.9
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(0.55, 0.75, 1.0)
	mat.emission_enabled = true
	mat.emission = Color(0.4, 0.6, 1.0)
	mat.emission_energy_multiplier = 2.2
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color.a = 0.85
	_orb.material_override = mat
	add_child(_orb)

	var light := OmniLight3D.new()
	light.light_color = Color(0.5, 0.7, 1.0)
	light.omni_range = 4.0
	light.light_energy = 1.1
	light.position.y = 0.9
	add_child(light)

	body_entered.connect(_on_body)

func _process(delta: float) -> void:
	_t += delta
	_orb.position.y = 0.9 + sin(_t * 2.2) * 0.12
	_orb.rotate_y(delta * 1.6)

func _on_body(body: Node3D) -> void:
	if not body.is_in_group("player"):
		return
	var game := get_parent()
	if game != null and game.has_method("add_souls"):
		game.add_souls(amount, false)
	set_deferred("monitoring", false)
	queue_free()
