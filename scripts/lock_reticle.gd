extends Control
## Lock-on reticle: a ring drawn over the locked body, sized by the projected
## distance from its feet to its head, so a knight and a cyclops both read at a
## glance no matter where the camera sits. Gold for a normal body, red for an
## elite.

var target: Node3D = null

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func _process(_delta: float) -> void:
	if target != null:
		queue_redraw()

func _draw() -> void:
	if target == null or not is_instance_valid(target) or not target.is_inside_tree():
		return
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var raw = target.get("height")
	var h: float = float(raw) if raw != null else 1.7
	var feet := target.global_position
	if cam.is_position_behind(feet):
		return
	var mid := cam.unproject_position(feet + Vector3.UP * h * 0.55)
	var top := cam.unproject_position(feet + Vector3.UP * h)
	var bot := cam.unproject_position(feet)
	var r := clampf(absf(bot.y - top.y) * 0.55, 22.0, 140.0)
	# The boss carries no "elite" field: reading it raw threw every frame.
	var raw_elite = target.get("elite")
	var elite := raw_elite != null and bool(raw_elite)
	var is_boss := target.is_in_group("boss")
	var tint := Color(1.0, 0.36, 0.3, 0.95) if (elite or is_boss) else Color(0.96, 0.8, 0.28, 0.95)
	draw_arc(mid, r, 0.0, TAU, 64, Color(0, 0, 0, 0.4), 5.0)
	draw_arc(mid, r, 0.0, TAU, 64, tint, 2.5)
	for i in 4:
		var a := float(i) * PI * 0.5
		var d := Vector2(cos(a), sin(a))
		draw_line(mid + d * (r - 9.0), mid + d * (r + 7.0), tint, 3.0)
	draw_circle(mid, 2.0, tint)
