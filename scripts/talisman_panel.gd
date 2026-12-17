extends Control
## Talisman sheet: the four rings, worn one at a time. Locked rows stay as
## silhouettes so the player knows what is still out there.

signal equip_requested(id: String)

const Talismans := preload("res://scripts/talismans.gd")

var found: Array = []
var equipped := ""
var list: VBoxContainer

func setup() -> void:
	_build()

func open(found_ids: Array, eq: String) -> void:
	found = found_ids
	equipped = eq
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
	card.offset_left = -330
	card.offset_right = 330
	card.offset_top = -300
	card.offset_bottom = 300
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.07, 0.07, 0.09, 0.98)
	style.border_color = Color(0.42, 0.35, 0.22)
	style.set_border_width_all(2)
	style.set_corner_radius_all(10)
	style.set_content_margin_all(18)
	card.add_theme_stylebox_override("panel", style)
	add_child(card)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	card.add_child(col)

	col.add_child(_label("التمائم", 26, Color(0.95, 0.88, 0.7)))
	col.add_child(_label("خاتم واحد يُرتدى في المرة — بدّل بحرية من هنا", 16, Color(0.75, 0.72, 0.6)))

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(scroll)
	list = VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 8)
	scroll.add_child(list)

	var back := _button("رجوع", Color(0.22, 0.22, 0.26))
	back.pressed.connect(close)
	col.add_child(back)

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
	b.add_theme_font_size_override("font_size", 16)
	var st := StyleBoxFlat.new()
	st.bg_color = tint
	st.set_corner_radius_all(8)
	b.add_theme_stylebox_override("normal", st)
	return b

func _refresh() -> void:
	for c in list.get_children():
		c.queue_free()
	for id in Talismans.ORDER:
		var owned: bool = found.has(id)
		var worn: bool = equipped == id
		var row := PanelContainer.new()
		var st := StyleBoxFlat.new()
		st.bg_color = Color(0.14, 0.12, 0.09) if worn else Color(0.09, 0.09, 0.11)
		st.border_color = Talismans.color_of(id) if owned else Color(0.22, 0.22, 0.26)
		st.set_border_width_all(2 if worn else 1)
		st.set_corner_radius_all(8)
		st.set_content_margin_all(10)
		row.add_theme_stylebox_override("panel", st)
		list.add_child(row)

		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 10)
		row.add_child(h)

		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(info)
		if owned:
			info.add_child(_label(Talismans.name_of(id), 19, Talismans.color_of(id).lightened(0.25)))
			info.add_child(_label(Talismans.desc_of(id), 15, Color(0.85, 0.85, 0.88)))
		else:
			info.add_child(_label("؟؟؟ — لم يُوجد بعد", 19, Color(0.5, 0.5, 0.55)))
			info.add_child(_label("مخفيّة في مكان ما من العالم", 15, Color(0.45, 0.45, 0.5)))

		if owned:
			var b := _button("اخلع" if worn else "ارتدِ", Color(0.42, 0.32, 0.16) if worn else Color(0.24, 0.30, 0.24))
			b.custom_minimum_size = Vector2(110, 50)
			b.pressed.connect(func() -> void: equip_requested.emit(id))
			h.add_child(b)
