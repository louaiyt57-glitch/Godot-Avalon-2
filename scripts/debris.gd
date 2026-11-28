extends RigidBody3D
## Debris chunk (broken plate, rock): pooled, collides with the world only, and
## freezes itself once it has been at rest for two seconds so a pile of rubble
## costs the physics step nothing.

const REST_SPEED := 0.45
const REST_TIME := 2.0
const LIFETIME := 7.0

var pool: Node = null
var _rest := 0.0
var _life := 0.0

func _ready() -> void:
	collision_layer = Layers.FX
	collision_mask = Layers.WORLD
	continuous_cd = false
	contact_monitor = false
	linear_damp = 1.2
	angular_damp = 1.6
	can_sleep = true
	freeze_mode = RigidBody3D.FREEZE_MODE_STATIC
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.16, 0.1, 0.16)
	shape.shape = box
	add_child(shape)
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.16, 0.1, 0.16)
	mi.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.32, 0.3, 0.28)
	mat.roughness = 0.95
	mi.material_override = mat
	add_child(mi)

func on_pool_acquire() -> void:
	freeze = false
	sleeping = false
	_rest = 0.0
	_life = 0.0

func on_pool_release() -> void:
	freeze = true
	pool = null

## Called by the game right after acquire(): throw the chunk out of the corpse.
func launch(velocity_out: Vector3, spin: Vector3) -> void:
	linear_velocity = velocity_out
	angular_velocity = spin

func _physics_process(delta: float) -> void:
	if freeze:
		return
	_life += delta
	if _life > LIFETIME:
		_retire()
		return
	if linear_velocity.length() < REST_SPEED:
		_rest += delta
		if _rest >= REST_TIME:
			# Debris sleeping: the chunk keeps its pose and stops simulating.
			# Spin is ignored on purpose, a box can keep turning in place on a
			# flat floor for ever and that would never sleep.
			freeze = true
			sleeping = true
	else:
		_rest = 0.0

func _retire() -> void:
	freeze = true
	if pool != null:
		pool.release(self)
	else:
		queue_free()
