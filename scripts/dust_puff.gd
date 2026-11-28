extends Node3D
## One sprint footstep's dust: a few soft, billboarded quads that rise and fade
## in half a second, then park themselves back in the pool. No physics, no
## lights, no textures — three quads and an alpha ramp, so a sprint costs the
## frame almost nothing.

const LIFE := 0.5
const RISE := 0.45
const BITS := 3

var pool: Node = null
var _t := 0.0
var _bits: Array[MeshInstance3D] = []
var _mats: Array[StandardMaterial3D] = []
var _base: Array[Vector3] = []

func _ready() -> void:
	visible = false
	for i in BITS:
		var mi := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(0.5, 0.5)
		mi.mesh = q
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.62, 0.56, 0.44, 0.0)
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mat.disable_receive_shadows = true
		mi.material_override = mat
		add_child(mi)
		_bits.append(mi)
		_mats.append(mat)
		_base.append(Vector3(randf_range(-0.18, 0.18), 0.05, randf_range(-0.18, 0.18)))

func on_pool_acquire() -> void:
	_t = 0.0
	visible = true
	for i in _bits.size():
		_bits[i].position = _base[i]
		_bits[i].scale = Vector3.ONE * randf_range(0.45, 0.75)
	_bits[0].rotation.y = randf() * TAU

func on_pool_release() -> void:
	visible = false

func _process(delta: float) -> void:
	_t += delta
	var p := clampf(_t / LIFE, 0.0, 1.0)
	var fade := (1.0 - p) * 0.55
	for i in _bits.size():
		var mi := _bits[i]
		mi.position = _base[i] + Vector3(0.0, RISE * p, 0.0)
		mi.scale = Vector3.ONE * (0.5 + 1.5 * p)
		var c := _mats[i].albedo_color
		_mats[i].albedo_color = Color(c.r, c.g, c.b, fade)
	if p >= 1.0 and pool != null:
		pool.release(self)
