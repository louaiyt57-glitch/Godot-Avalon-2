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
## Skill tree: how many extra bodies one shot passes through, and who to tell.
var pierce := 0
var on_hit: Callable = Callable()
var _seen: Array[int] = []

var _built := false
var _shape: CollisionShape3D
var _mi: MeshInstance3D
var _mesh: SphereMesh
var _mat: StandardMaterial3D
var _light: OmniLight3D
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

	# Bolts carry a small point light so they read on the dark map.
	_light = OmniLight3D.new()
	_light.light_color = Color(0.6, 0.9, 1.0)
	_light.light_energy = 2.0
	_light.omni_range = 3.0
	_light.shadow_enabled = false
	_light.visible = false
	add_child(_light)

	collision_layer = Layers.FX
	collision_mask = Layers.WORLD | Layers.ACTOR
	# No overlap detection at all: the shot is moved by raycast each step (see
	# _physics_process), so nothing but the query below touches physics.
	monitoring = false
	monitorable = false

func _ready() -> void:
	# Built once per pooled node, and inert (no overlap detection) while parked.
	_ensure_built()

func setup(d: float, s: float, color: Color, group: String, k: String) -> void:
	_ensure_built()
	dmg = d
	speed = s
	target_group = group
	kind = k
	_seen.clear()
	var r := 0.12 if kind == "arrow" else 0.28
	if kind == "bolt":
		r = 0.07
	_mesh.radius = r
	_mesh.height = r * 2.0
	_mat.albedo_color = color
	_mat.emission = color
	_mat.emission_energy_multiplier = 6.0 if kind == "bolt" else 2.0
	# Energy bolts carry their own light so they read on a dark map.
	if _light != null:
		_light.visible = kind == "bolt"
		_light.light_color = color
	_flying = true

func on_pool_acquire() -> void:
	life = 3.0
	_flying = true

func on_pool_release() -> void:
	_flying = false
	shooter = null
	pool = null

func _physics_process(delta: float) -> void:
	if not _flying:
		return
	life -= delta
	if life <= 0.0:
		_finish()
		return
	# Kinematic sweep instead of a rigid body or an Area overlap: one ray that
	# spans the whole step, so a 34 m/s arrow cannot tunnel through a 0.45 m
	# enemy even when physics runs at 30 Hz.
	var from := global_position
	var to := from + dir * speed * delta
	var space := get_world_3d().direct_space_state
	if space != null:
		# Player shots test world and actors; a bolt aimed at the player has to
		# see the player's own layer too or it sails straight through them.
		var mask := Layers.WORLD | Layers.ACTOR
		if target_group == "player":
			mask |= Layers.PLAYER
		var q := PhysicsRayQueryParameters3D.create(from, to, mask)
		q.collide_with_areas = false
		q.collide_with_bodies = true
		q.hit_from_inside = false
		if shooter is CollisionObject3D:
			q.exclude = [shooter.get_rid()]
		var hit := space.intersect_ray(q)
		if not hit.is_empty():
			global_position = hit.position
			var body: Object = hit.collider
			var hit_id := body.get_instance_id() if body != null else 0
			if body != null and body.has_method("take_hit") and body.is_in_group(target_group) and not _seen.has(hit_id):
				_seen.append(hit_id)
				body.take_hit(dmg, global_position - dir)
				if on_hit.is_valid():
					on_hit.call(kind, global_position)
				# Piercing Round: step past this body and keep the same shot alive.
				if pierce > 0:
					pierce -= 1
					global_position = to
					return
			_impact()
			_finish()
			return
	global_position = to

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
	sparks.amount = 8
	sparks.lifetime = 0.3
	sparks.explosiveness = 1.0
	sparks.direction = Vector3.UP
	sparks.spread = 180.0
	sparks.initial_velocity_min = 3.0
	sparks.initial_velocity_max = 6.0
	var col := Gradient.new()
	col.set_color(0, Color(1.0, 0.6, 0.2) if kind == "fireball" else Color(0.8, 0.8, 0.8))
	col.set_color(1, Color(0.2, 0.1, 0.05))
	sparks.color_ramp = col
	Quality.cap_particles(sparks, 8)
	get_parent().add_child(sparks)
	sparks.global_position = global_position
	# the burst is one-shot; hand it to the reaper instead of a timer node
	sparks.finished.connect(func() -> void:
		var game := get_parent()
		if game != null and game.get("reaper") != null:
			game.reaper.enqueue(sparks)
		else:
			sparks.queue_free())
