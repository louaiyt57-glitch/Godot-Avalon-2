extends Area3D
## A talisman resting in the world: a ring of coloured light over a thin beam,
## picked up once by walking into it.

const Talismans := preload("res://scripts/talismans.gd")

var ring_id := ""
var _t := 0.0
var _ring: MeshInstance3D

func _ready() -> void:
	add_to_group("ring_relics")
	monitoring = true
	monitorable = true
	collision_layer = 0
	collision_mask = Layers.PLAYER
	var shape := CollisionShape3D.new()
	var s := SphereShape3D.new()
	s.radius = 1.6
	shape.shape = s
	shape.position.y = 0.9
	add_child(shape)

	var tint: Color = Talismans.color_of(ring_id)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = tint
	mat.emission_enabled = true
	mat.emission = tint
	mat.emission_energy_multiplier = 2.0

	_ring = MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.24
	torus.outer_radius = 0.44
	torus.rings = 24
	torus.ring_segments = 10
	_ring.mesh = torus
	_ring.rotation.x = PI * 0.5
	_ring.position.y = 1.0
	_ring.material_override = mat
	add_child(_ring)

	var beam := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.07
	cyl.bottom_radius = 0.16
	cyl.height = 5.0
	beam.mesh = cyl
	beam.position.y = 2.5
	var beam_mat := StandardMaterial3D.new()
	beam_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	beam_mat.albedo_color = Color(tint.r, tint.g, tint.b, 0.28)
	beam_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	beam_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	beam.material_override = beam_mat
	add_child(beam)

	var light := OmniLight3D.new()
	light.light_color = tint
	light.omni_range = 5.0
	light.light_energy = 1.3
	light.position.y = 1.1
	add_child(light)

	body_entered.connect(_on_body)

func _process(delta: float) -> void:
	_t += delta
	_ring.position.y = 1.0 + sin(_t * 2.0) * 0.12
	_ring.rotate_y(delta * 1.4)

func _on_body(body: Node3D) -> void:
	if not body.is_in_group("player"):
		return
	var game := get_parent()
	if game != null and game.has_method("collect_ring"):
		game.call("collect_ring", ring_id)
	set_deferred("monitoring", false)
	queue_free()
