extends Control
## Level-up and respec panel. Owns the *pending* allocation only: the game keeps
## the souls and the character sheet, and pays what is confirmed here.
##
## Every row shows the live value and what the next point would make it, so the
## player sees the trade before any soul leaves their pocket.

signal confirmed(picks: Dictionary, cost: int)
signal respec_requested()

const StatsScript := preload("res://scripts/stats.gd")

var stats: RefCounted
var souls := 0
var picks := {}
var cost := 0

var rows := {}
var souls_label: Label
var level_label: Label
var confirm_btn: Button
var respec_btn: Button

func setup(sheet: RefCounted) -> void:
	stats = sheet
	_build()

func open(p_souls: int) -> void:
	souls = p_souls
	picks.clear()
	cost = 0
	visible = true
	_refresh()

func close() -> void:
	visible = false

func _build() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.02, 0.03, 0.86)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)

	var card := PanelContainer.new()
	card.anchor_left = 0.5
	card.anchor_right = 0.5
	card.anchor_top = 0.5
	card.anchor_bottom = 0.5
	card.offset_left = -330
	card.offset_right = 330
	card.offset_top = -340
	card.offset_bottom = 340
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.07, 0.07, 0.09, 0.98)
	style.border_color = Color(0.42, 0.35, 0.22)
	style.set_border_width_all(2)
	style.set_corner_radius_all(10)
	style.set_content_margin_all(20)
	card.add_theme_stylebox_override("panel", style)
	add_child(card)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	card.add_child(col)

	level_label = _label("تطوير القدرات", 28, Color(0.95, 0.88, 0.7))
	col.add_child(level_label)
	souls_label = _label("", 20, Color(0.75, 0.72, 0.6))
	col.add_child(souls_label)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 8)
	for t in ["", "الآن ← بعد النقطة", "", ""]:
		var h := _label(t, 15, Color(0.55, 0.55, 0.6))
		h.custom_minimum_size.x = 230 if t == "" and header.get_child_count() == 0 else 0
		header.add_child(h)
	col.add_child(header)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(scroll)
	var grid := VBoxContainer.new()
	grid.add_theme_constant_override("separation", 8)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(grid)

	for key in StatsScript.KEYS:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		grid.add_child(row)

		var name_label := _label(stats.LABELS[key], 17, Color(0.9, 0.88, 0.82))
		name_label.custom_minimum_size.x = 210
		name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		row.add_child(name_label)

		var minus := _small_button("−")
		minus.pressed.connect(_on_minus.bind(key))
		row.add_child(minus)

		var value := _label("", 16, Color(0.8, 0.85, 0.9))
		value.custom_minimum_size.x = 250
		row.add_child(value)

		var plus := _small_button("+")
		plus.pressed.connect(_on_plus.bind(key))
		row.add_child(plus)

		rows[key] = {"value": value, "minus": minus}

	var tools := HBoxContainer.new()
	tools.add_theme_constant_override("separation", 10)
	col.add_child(tools)

	confirm_btn = _wide_button("صرف الأرواح", Color(0.24, 0.4, 0.26))
	confirm_btn.pressed.connect(_on_confirm)
	tools.add_child(confirm_btn)

	var reset_btn := _wide_button("إلغاء التوزيع", Color(0.3, 0.3, 0.34))
	reset_btn.pressed.connect(func() -> void: picks.clear(); cost = 0; _refresh())
	tools.add_child(reset_btn)

	respec_btn = _wide_button("إعادة توزيع", Color(0.34, 0.26, 0.2))
	respec_btn.pressed.connect(func() -> void: respec_requested.emit())
	tools.add_child(respec_btn)

	var back := _wide_button("رجوع", Color(0.22, 0.22, 0.26))
	back.pressed.connect(close)
	col.add_child(back)

	visible = false

func _label(text: String, size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l

func _small_button(text: String) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(54, 54)
	b.add_theme_font_size_override("font_size", 26)
	return b

func _wide_button(text: String, tint: Color) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, 54)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.add_theme_font_size_override("font_size", 18)
	var st := StyleBoxFlat.new()
	st.bg_color = tint
	st.set_corner_radius_all(8)
	b.add_theme_stylebox_override("normal", st)
	return b

## One point costs whatever the character level would charge next, so buying
## five points in the panel costs exactly what buying them one by one would.
func _next_cost() -> int:
	return StatsScript.cost_for(stats.character_level() + _pending_total())

func _pending_total() -> int:
	var n := 0
	for v in picks.values():
		n += int(v)
	return n

func _on_plus(key: String) -> void:
	if int(stats.levels[key]) + int(picks.get(key, 0)) >= StatsScript.HARD_CAP:
		return
	if cost + _next_cost() > souls:
		return
	picks[key] = int(picks.get(key, 0)) + 1
	cost += _next_cost()
	_refresh()

func _on_minus(key: String) -> void:
	if int(picks.get(key, 0)) <= 0:
		return
	# refund the dearest pending point: the last one bought
	cost -= StatsScript.cost_for(stats.character_level() + _pending_total() - 1)
	picks[key] = int(picks[key]) - 1
	if int(picks[key]) == 0:
		picks.erase(key)
	_refresh()

func _on_confirm() -> void:
	if _pending_total() <= 0 or cost > souls:
		return
	var out := picks.duplicate()
	var paid := cost
	picks.clear()
	cost = 0
	confirmed.emit(out, paid)
	_refresh()

func _refresh() -> void:
	if stats == null:
		return
	level_label.text = "تطوير القدرات — المستوى %d" % (stats.character_level() + _pending_total())
	souls_label.text = "الأرواح: %d · التكلفة: %d · الباقي: %d" % [souls, cost, souls - cost]
	for key in StatsScript.KEYS:
		var n := int(picks.get(key, 0))
		var lvl := int(stats.levels[key])
		var row: Dictionary = rows[key]
		if n > 0:
			# show what the pending points turn the row into, not just +n levels
			var now_text: String = stats._label_value(key)
			stats.levels[key] = lvl + n
			var after_text: String = stats._label_value(key)
			stats.levels[key] = lvl
			row["value"].text = "%s ← %s" % [now_text, after_text]
			row["value"].add_theme_color_override("font_color", Color(0.65, 0.9, 0.7))
		else:
			row["value"].text = "%s  (مستوى %d)" % [stats._label_value(key), lvl]
			row["value"].add_theme_color_override("font_color", Color(0.8, 0.85, 0.9))
		row["minus"].disabled = n <= 0
	confirm_btn.text = "صرف %d روح" % cost if cost > 0 else "صرف الأرواح"
	confirm_btn.disabled = _pending_total() <= 0 or cost > souls
	var rc: int = stats.respec_cost()
	respec_btn.text = "إعادة توزيع (%d)" % rc
	respec_btn.disabled = souls < rc or stats.character_level() <= 1
