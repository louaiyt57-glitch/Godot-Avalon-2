extends Label3D
## Floating damage number: rises and fades above the hit point.
## Pooled: it hides itself when done and is handed back for the next hit.

var life := 0.85
var age := 0.0
var rise := Vector3(0, 1.3, 0)
var pool: Node = null

func setup(amount: float, heavy: bool) -> void:
	text = str(int(round(amount)))
	billboard = BaseMaterial3D.BILLBOARD_ENABLED
	font_size = 128 if heavy else 92
	outline_size = 22
	modulate = Color(1.0, 0.82, 0.25) if heavy else Color(1, 1, 1)
	outline_modulate = Color(0.05, 0.02, 0.02, 0.9)
	no_depth_test = true

func on_pool_acquire() -> void:
	age = 0.0
	modulate.a = 1.0
	scale = Vector3.ONE

func _process(delta: float) -> void:
	age += delta
	var t := clampf(age / life, 0.0, 1.0)
	position += rise * delta * (1.0 - t * 0.6)
	modulate.a = 1.0 - t * t
	if t >= 1.0:
		if pool != null and is_instance_valid(pool):
			pool.release(self)
		else:
			queue_free()
