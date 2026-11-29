extends Control
## Skill-tree sheet: four branch tabs, one scrollable list of nodes per branch,
## and a buy button on each row. Data comes from scripts/skill_tree.gd; the game
## keeps the souls and pays on `purchase(id)`.

signal purchase_requested(id: String)
signal respec_requested()

const SkillScript := preload("res://scripts/skill_tree.gd")

var tree: RefCounted
var souls := 0
var branch := "blade"

var souls_label: Label
var tabs := {}
var list: VBoxContainer
var respec_btn: Button

func setup(skill_tree: RefCounted) -> void:
	tree = skill_tree
	_build()

func open(p_souls: int) -> void:
	souls = p_souls
	visible = true
	_refresh()

func close() -> void:
	visible = false

func _build() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.02, 0.03, 0.88)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)

	var card := PanelContainer.new()
	card.anchor_left = 0.5
	card.anchor_right = 0.5
	card.anchor_top = 0.5
	card.anchor_bottom = 0.5
	card.offset_left = -350
	card.offset_right = 350
	card.offset_top = -350
	card.offset_bottom = 350
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.07, 0.07, 0.09, 0.98)
	style.border_color = Color(0.42, 0.35, 0.22)
	style.set_border_width_all(2)
	style.set_corner_radius_all(10)
	style.set_content_margin_all(18)
	card.add_theme_stylebox_override("panel", style)
	add_child(card)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	card.add_child(col)

	col.add_child(_label("شجرة المهارات", 26, Color(0.95, 0.88, 0.7)))
	souls_label = _label("", 18, Color(0.75, 0.72, 0.6))
	col.add_child(souls_label)

	var tab_row := HBoxContainer.new()
	tab_row.add_theme_constant_override("separation", 6)
	col.add_child(tab_row)
	for b in SkillScript.BRANCHES:
		var t := Button.new()
		t.text = SkillScript.BRANCH_NAMES[b]
		t.custom_minimum_size = Vector2(0, 50)
		t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		t.add_theme_font_size_override("font_size", 15)
		t.pressed.connect(_select_branch.bind(b))
		tab_row.add_child(t)
		tabs[b] = t

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(scroll)
	list = VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 6)
	scroll.add_child(list)

	var tools := HBoxContainer.new()
	tools.add_theme_constant_override("separation", 8)
	col.add_child(tools)
	respec_btn = _button("إعادة تعيين (استرداد 50%)", Color(0.34, 0.26, 0.2))
	respec_btn.pressed.connect(func() -> void: respec_requested.emit())
	tools.add_child(respec_btn)
	var back := _button("رجوع", Color(0.22, 0.22, 0.26))
	back.pressed.connect(close)
	tools.add_child(back)

	visible = false

func _label(text: String, size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l

func _button(text: String, tint: Color) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, 50)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.add_theme_font_size_override("font_size", 16)
	var st := StyleBoxFlat.new()
	st.bg_color = tint
	st.set_corner_radius_all(8)
	b.add_theme_stylebox_override("normal", st)
	return b

func _select_branch(b: String) -> void:
	branch = b
	_refresh()

func _refresh() -> void:
	if tree == null:
		return
	souls_label.text = "الأرواح: %d · المفتوح: %d من %d" % [souls, tree.count(), SkillScript.DEFS.size()]
	for b in SkillScript.BRANCHES:
		var owned := 0
		for d in tree.defs_for(b):
			if tree.has(d["id"]):
				owned += 1
		tabs[b].text = "%s %d/%d" % [SkillScript.BRANCH_NAMES[b], owned, tree.defs_for(b).size()]
	for c in list.get_children():
		# out of the tree now, not at the end of the frame: queue_free alone left
		# the old rows drawn (and pressable) beside the new ones for one frame.
		list.remove_child(c)
		c.queue_free()
	for d in tree.defs_for(branch):
		list.add_child(_row(d))
	respec_btn.disabled = tree.count() == 0

func _row(d: Dictionary) -> Control:
	var owned: bool = tree.has(d["id"])
	var avail: bool = tree.is_available(d)
	var row := PanelContainer.new()
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.12, 0.12, 0.14) if not owned else Color(0.13, 0.18, 0.14)
	st.set_corner_radius_all(6)
	st.set_content_margin_all(8)
	row.add_theme_stylebox_override("panel", st)

	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 8)
	row.add_child(line)

	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.add_theme_constant_override("separation", 2)
	line.add_child(text)
	var title := _label("%s  ·  %s" % [d["ar"], d["en"]], 17, Color(0.92, 0.9, 0.84))
	text.add_child(title)
	var sub := _label(d["desc"], 14, Color(0.7, 0.72, 0.7))
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.add_child(sub)
	var meta := "%s · %d روح" % [_kind_ar(d["kind"]), int(d["souls"])]
	if int(d["focus"]) > 0:
		meta += " · %d FOCUS للاستخدام" % int(d["focus"])
	if d["req"] != "":
		meta += " · يتطلب: %s" % tree.by_id(d["req"]).get("ar", d["req"])
	var meta_label := _label(meta, 13, Color(0.6, 0.58, 0.5))
	meta_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.add_child(meta_label)

	var btn := Button.new()
	btn.custom_minimum_size = Vector2(110, 50)
	btn.add_theme_font_size_override("font_size", 15)
	if owned:
		btn.text = "مفتوح"
		btn.disabled = true
	elif not avail:
		btn.text = "مقفل"
		btn.disabled = true
	elif souls < int(d["souls"]):
		btn.text = "%d روح" % int(d["souls"])
		btn.disabled = true
	else:
		btn.text = "افتح %d" % int(d["souls"])
		btn.pressed.connect(func() -> void: purchase_requested.emit(d["id"]))
	line.add_child(btn)
	return row

func _kind_ar(kind: String) -> String:
	match kind:
		"active":
			return "فعّالة"
		"mechanical":
			return "ميكانيكية"
	return "سلبية"
