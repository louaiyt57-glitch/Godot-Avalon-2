extends Area3D
## Projectile: arrows and fireballs. Flies straight, hits the first target.
## Pooled: nodes, shape and material are built once and reused per shot.

var dir := Vector3.FORWARD
var speed := 30.0
var dmg := 30.0
var target_group := "enemies"
var kind := "arrow"
var life := 3.0
## The body that fired it: ignored so the shot cannot die on its shooter.
var shooter: Node3D = null
## Set by the game so a spent projectile goes back to the pool.
var pool: Node = null

var _built := false
var _shape: CollisionShape3D
var _mi: MeshInstance3D
var _mesh: SphereMesh
var _mat: StandardMaterial3D
var _flying := false

func _ensure_built() -> void:
	if _built:
		return
	_built = true
	_shape = CollisionShape3D.new()
	var sph := SphereShape3D.new()
	sph.radius = 0.3
	_shape.shape = sph
	add_child(_shape)

	_mi = MeshInstance3D.new()
	_mesh = SphereMesh.new()
	_mi.mesh = _mesh
	_mat = StandardMaterial3D.new()
	_mat.emission_enabled = true
	_mat.emission_energy_multiplier = 2.0
	_mi.material_override = _mat
	add_child(_mi)

	collision_layer = 0
	collision_mask = 1 | 2
	body_entered.connect(_on_body)

func setup(d: float, s: float, color: Color, group: String, k: String) -> void:
	_ensure_built()
	dmg = d
	speed = s
	target_group = group
	kind = k
	var r := 0.12 if kind == "arrow" else 0.28
	_mesh.radius = r
	_mesh.height = r * 2.0
	_mat.albedo_color = color
	_mat.emission = color
	_flying = true

func on_pool_acquire() -> void:
	life = 3.0
	_shooter_grace = 0.0
	_flying = true

func on_pool_release() -> void:
	_flying = false
	shooter = null
	pool = null

var _shooter_grace := 0.0

func _physics_process(delta: float) -> void:
	if not _flying:
		return
	global_position += dir * speed * delta
	life -= delta
	# never hit the body that fired it, even on the frame it spawns
	_shooter_grace += delta
	if life <= 0.0:
		_finish()

func _on_body(body: Node3D) -> void:
	if not _flying:
		return
	if body == shooter and _shooter_grace < 0.25:
		return
	if body.is_in_group(target_group):
		body.take_hit(dmg, global_position - dir)
		_impact()
		_finish()

func _finish() -> void:
	_flying = false
	if pool != null and is_instance_valid(pool):
		pool.release(self)
	else:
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
	# the burst is one-shot; hand it to the reaper instead of a timer node
	sparks.finished.connect(func() -> void:
		var game := get_parent()
		if game != null and game.get("reaper") != null:
			game.reaper.enqueue(sparks)
		else:
			sparks.queue_free())
