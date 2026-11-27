extends MeshInstance3D
## Short-lived scan-line veil spawned by the teleport dodge.

var life := 0.45
var age := 0.0
var mat: ShaderMaterial

func _ready() -> void:
	mat = material_override as ShaderMaterial
	set_process(true)

func _process(delta: float) -> void:
	age += delta
	var t := clampf(age / life, 0.0, 1.0)
	if mat != null:
		mat.set_shader_parameter("fade", 1.0 - t)
		mat.set_shader_parameter("step_seed", age * 6.0)
		mat.set_shader_parameter("stretch", 0.6 * t)
	if t >= 1.0:
		queue_free()
