extends Node
## Opening quest line: a short tutorial chain that teaches the loop, then
## points at the boss. Lives on the HUD as one line plus a toast on completion.

signal quest_completed(id: String)

## id, title, what to do; the first unfinished one is the active objective.
const STEPS := [
	{"id": "training", "title": "تدريب: اقضِ على 3 فرسان", "goal": 3},
	{"id": "bonfire", "title": "استرح عند نار المخيم"},
	{"id": "treasure", "title": "افتح صندوق الكنز في الغرفة الشرقية"},
	{"id": "boss", "title": "اهزم الزعيم في الساحة الكبرى"},
	{"id": "forest", "title": "اخرج من المتاهة واقضِ على 4 وحوش في الغابة", "goal": 4},
	{"id": "town", "title": "ادخل المدينة من العصور الوسطى"},
	{"id": "lich", "title": "اهزم الليتش في نهاية المتاهة"},
]

var progress := 0        # index of the active step
var kills := 0
var completed := {}
var label: Label
var toast: Label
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
	_refresh()

func _process(delta: float) -> void:
	if _toast_t > 0.0:
		_toast_t -= delta
		if _toast_t <= 0.0:
			toast.visible = false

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
