extends Node
## Opening quest line: a short tutorial chain that teaches the loop, then
## points at the boss. Lives on the HUD as one line plus a toast on completion.

signal quest_completed(id: String)

## id, title, what to do; the first unfinished one is the active objective.
const STEPS := [
	{"id": "training", "title": "تدريب: اقضِ على 3 هياكل", "goal": 3},
	{"id": "bonfire", "title": "استرح عند نار المخيم"},
	{"id": "treasure", "title": "افتح صندوق الكنز في الغرفة الشرقية"},
	{"id": "boss", "title": "اهزم الزعيم في الساحة الكبرى"},
	{"id": "forest", "title": "اخرج من المتاهة واقضِ على 4 وحوش في الغابة", "goal": 4},
	{"id": "town", "title": "ادخل المدينة من العصور الوسطى"},
	{"id": "lich", "title": "اهزم الليتش في نهاية المتاهة"},
]

## Where each step happens, when it is not a place the game already stores.
const FOREST_POINT := Vector3(198.0, 0.0, 0.0)

var progress := 0        # index of the active step
var kills := 0
var completed := {}
var label: Label
var toast: Label
## Objective needle: a small brass chevron that turns toward the active step's
## place, with the distance beside it. Three HUD lines, no map — the souls way.
var needle: Polygon2D
var dist_label: Label
var _toast_t := 0.0

func setup(ui: CanvasLayer, font: FontFile) -> void:
	label = Label.new()
	label.position = Vector2(24, 164)
	label.add_theme_font_override("font", font)
	label.add_theme_font_size_override("font_size", 18)
	label.add_theme_color_override("font_color", Color(0.95, 0.87, 0.62))
	ui.add_child(label)

	toast = Label.new()
	toast.anchor_left = 0.5
	toast.anchor_right = 0.5
	toast.offset_left = -260
	toast.offset_right = 260
	toast.offset_top = 128
	toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast.add_theme_font_override("font", font)
	toast.add_theme_font_size_override("font_size", 24)
	toast.add_theme_color_override("font_color", Color(1.0, 0.9, 0.55))
	toast.visible = false
	ui.add_child(toast)

	needle = Polygon2D.new()
	needle.name = "ObjectiveNeedle"
	needle.polygon = PackedVector2Array([Vector2(0, -8), Vector2(7, 7),
		Vector2(0, 2), Vector2(-7, 7)])
	needle.color = Color(0.95, 0.87, 0.62, 0.85)
	needle.position = Vector2(32, 228)
	needle.visible = false
	ui.add_child(needle)

	dist_label = Label.new()
	dist_label.name = "ObjectiveDistance"
	dist_label.position = Vector2(48, 216)
	dist_label.size = Vector2(96, 20)
	dist_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	dist_label.text_direction = Control.TEXT_DIRECTION_LTR
	dist_label.add_theme_font_override("font", font)
	dist_label.add_theme_font_size_override("font_size", 15)
	dist_label.add_theme_color_override("font_color", Color(0.78, 0.72, 0.55))
	dist_label.visible = false
	ui.add_child(dist_label)
	_refresh()

func _process(delta: float) -> void:
	if _toast_t > 0.0:
		_toast_t -= delta
		if _toast_t <= 0.0:
			toast.visible = false
	_update_needle()

func refresh() -> void:
	_refresh()


func _refresh() -> void:
	if progress >= STEPS.size():
		label.text = "اكتملت المهام الأولى — تابع استكشاف الخريطة"
		return
	var s: Dictionary = STEPS[progress]
	if s.has("goal"):
		label.text = "المهمة: %s  (%d/%d)" % [s.title, kills, s.goal]
	else:
		label.text = "المهمة: %s" % s.title

func on_enemy_killed() -> void:
	if progress >= STEPS.size():
		return
	var s: Dictionary = STEPS[progress]
	if not s.has("goal"):
		return
	kills += 1
	if kills >= int(s["goal"]):
		_complete()
	_refresh()


func on_city() -> void:
	if _is_active("town"):
		_complete()


func on_lich() -> void:
	if _is_active("lich"):
		_complete()

func on_bonfire() -> void:
	if _is_active("bonfire"):
		_complete()

func on_treasure() -> void:
	if _is_active("treasure"):
		_complete()

func on_boss() -> void:
	if _is_active("boss"):
		_complete()

func _is_active(id: String) -> bool:
	return progress < STEPS.size() and STEPS[progress].id == id

func _complete() -> void:
	var s: Dictionary = STEPS[progress]
	completed[s.id] = true
	progress += 1
	kills = 0
	toast.text = "أُنجزت المهمة: %s" % s.title
	toast.visible = true
	_toast_t = 3.0
	quest_completed.emit(s.id)
	_refresh()

# ------------------------------------------------------------ objective needle

## World point of the active step, or null when the step has no place.
func _objective_point() -> Variant:
	if progress >= STEPS.size():
		return null
	var g := get_parent()
	if g == null:
		return null
	var info: Dictionary = g.get("world_info") if g.get("world_info") != null else {}
	match String(STEPS[progress].id):
		"training":
			return info.get("training", null)
		"bonfire":
			return info.get("bonfire", null)
		"treasure":
			return info.get("treasure", null)
		"boss":
			return info.get("boss", null)
		"forest":
			return FOREST_POINT
		"town":
			return g.get("city_pos")
		"lich":
			return g.get("lich_pos")
	return null

## A chevron that turns toward the objective relative to where the camera looks,
## plus the distance. Hidden inside 2.5 m, when the step has no place, and once
## the opening chain is over.
func _update_needle() -> void:
	if needle == null:
		return
	var g := get_parent()
	var pl: Node3D = g.get("player") if g != null else null
	var pt: Variant = _objective_point()
	if pl == null or pt == null or not pl.is_inside_tree():
		_hide_needle()
		return
	var target: Vector3 = pt
	var flat := Vector2(target.x - pl.global_position.x, target.z - pl.global_position.z)
	var dist := flat.length()
	if dist < 2.5:
		_hide_needle()
		return
	var ang := 0.0
	var cam := get_viewport().get_camera_3d()
	if cam != null:
		var fwd := -cam.global_transform.basis.z
		var flat_fwd := Vector2(fwd.x, fwd.z)
		if flat_fwd.length() > 0.001:
			ang = flat_fwd.angle_to(flat)
	if not needle.visible:
		needle.visible = true
		dist_label.visible = true
	# its own row, right under the objective line, so a wrapped line never
	# lands on top of it
	var row_y := label.position.y + label.get_combined_minimum_size().y + 2.0
	needle.position = Vector2(32, row_y + 11.0)
	dist_label.position = Vector2(48, row_y - 1.0)
	needle.rotation = ang
	var line := "%d M" % int(round(dist))
	if line != dist_label.text:
		dist_label.text = line

func _hide_needle() -> void:
	if needle != null and needle.visible:
		needle.visible = false
		dist_label.visible = false
