extends CanvasLayer
## Mobile touch layer: virtual joystick, camera drag area, action buttons.
## Built only when running on a touch device; keyboard input is untouched.

var player: Node = null

var joy_base: Control
var joy_knob: Control
var joy_touch_index := -1
var joy_center := Vector2.ZERO
var joy_grab := Vector2.ZERO

var cam_touch_index := -1
var cam_last := Vector2.ZERO

const BTN := 74

const WEAPON_LABELS := ["SWORD", "PISTOL", "MAG"]

var wpn_btn: Button
var kindle_btn: Button
var forge_btn: Button
var resin_btn: Button
var art_btn: Button
var warp_btn: Button
var tp_btn: Button
var guard_btn: Button
var guard_index := -1
var _btns: Array[Button] = []

func _process(_delta: float) -> void:
	if guard_btn != null and player != null and guard_index == -1 and player.guard_held:
		player.touch_guard(false)
	# Resin: the button carries the charges left, and the seconds once lit.
	if resin_btn != null and player != null:
		var lit: bool = player.resin_lit()
		if lit:
			resin_btn.visible = true
			resin_btn.text = "%ds" % ceili(player.resin_left())
			resin_btn.modulate = Color(1.0, 0.62, 0.28)
		elif int(player.resin) > 0 and int(player.weapon) == 0:
			resin_btn.visible = true
			resin_btn.text = "RES\n%d" % int(player.resin)
			resin_btn.modulate = Color.WHITE
		else:
			resin_btn.visible = false
	# Kindle: the button exists only while the fire is in reach and can grow.
	if kindle_btn != null:
		var g := get_parent()
		var offer: bool = g.has_method("kindle_offer") and bool(g.call("kindle_offer"))
		kindle_btn.visible = offer
		if offer:
			kindle_btn.text = "KND\n%d" % int(g.call("kindle_cost"))
	# Forge: same rule as the key prompt — shards in hand and a free level.
	if forge_btn != null:
		var fg := get_parent()
		var forge: bool = fg.has_method("forge_offer") and bool(fg.call("forge_offer"))
		forge_btn.visible = forge
		if forge:
			forge_btn.text = "FRG\n%d" % int(fg.call("blade_cost"))
	# Weapon art: dim when focus is short or the art is cooling down.
	if art_btn != null and player != null:
		art_btn.modulate = Color.WHITE if bool(player.art_ready()) else Color(1, 1, 1, 0.4)
	var warp_g := get_parent()
	if warp_btn != null:
		warp_btn.visible = warp_g.has_method("warp_offer") and bool(warp_g.call("warp_offer"))
	if tp_btn == null or player == null:
		return
	var n: int = player.tp_charges()
	if n > 0:
		tp_btn.text = "TP %d" % n
		tp_btn.modulate = Color.WHITE
	else:
		var left := 0.0
		if player.teleport != null:
			left = player.teleport.get_cooldown_left()
		tp_btn.text = "%ds" % ceili(left)
		tp_btn.modulate = Color(1, 1, 1, 0.45)

func _ready() -> void:
	if OS.get_name() != "Android" and not OS.has_environment("AVALON_TOUCH_UI"):
		return
	player = get_parent().get_node_or_null("Player")
	# Mouse emulation only follows the FIRST finger: while the left thumb holds
	# the joystick, no other button ever receives the emulated mouse events.
	# Disable it and drive buttons from raw ScreenTouch events instead.
	Input.emulate_mouse_from_touch = false
	_build_ui()

func _build_ui() -> void:
	layer = 5

	# --- virtual joystick (left bottom) ---
	joy_base = Control.new()
	joy_base.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	joy_base.position = Vector2(24, -184)
	joy_base.custom_minimum_size = Vector2(160, 160)
	add_child(joy_base)
	_draw_circle(joy_base, 160, Color(1, 1, 1, 0.10))

	joy_knob = Control.new()
	joy_knob.custom_minimum_size = Vector2(72, 72)
	joy_base.add_child(joy_knob)
	joy_knob.position = Vector2(44, 44)
	_draw_circle(joy_knob, 72, Color(1, 1, 1, 0.28))

	# --- camera drag layer (whole screen behind buttons) ---
	var cam_area := Control.new()
	cam_area.set_anchors_preset(Control.PRESET_FULL_RECT)
	cam_area.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(cam_area)
	cam_area.gui_input.connect(_on_cam_input)

	# --- action buttons ---
	# Left thumb: ROLL sits beside the joystick zone (move + dodge together).
	_button(Vector2(300, -104), "ROLL", Color(0.5, 0.5, 0.6, 0.55), func() -> void: player.touch_roll(), 84, Vector2(0, 1))
	# Teleport dodge: 3 charges, then a 7 s cooldown; label shows what's left.
	tp_btn = _button(Vector2(300, -216), "TP 3", Color(0.35, 0.75, 0.95, 0.6), func() -> void: player.touch_dash(), 72, Vector2(0, 1))
	# Right thumb: ATK attacks with the equipped weapon (melee, arrow or spell).
	_button(Vector2(-110, -110), "ATK", Color(0.9, 0.3, 0.2, 0.62), func() -> void: player.touch_light(), 96)
	_button(Vector2(-220, -190), "HVY", Color(0.85, 0.5, 0.15, 0.55), func() -> void: player.touch_heavy(), 76)
	_button(Vector2(-110, -352), "LOCK", Color(0.7, 0.7, 0.8, 0.5), func() -> void: player.touch_lock_on(), 62)
	# GUARD is a hold: keep the finger down to keep the blade up.
	guard_btn = _hold_button(Vector2(-220, -300), "GRD", Color(0.42, 0.62, 0.8, 0.55), 72)
	# EST far top-left of the cluster: hard to fat-finger.
	_button(Vector2(-352, -240), "EST", Color(0.9, 0.7, 0.2, 0.5), func() -> void: player.touch_estus(), 62)
	# Kindle the flame: sits under EST, appears only at the fire with souls in hand.
	kindle_btn = _button(Vector2(-352, -128), "KND", Color(1.0, 0.55, 0.15, 0.62), func() -> void:
		var g := get_parent()
		if g.has_method("kindle"):
			g.call("kindle"), 62)
	kindle_btn.visible = false
	# Forge: only while the fire offers a level the pouch can pay for.
	forge_btn = _button(Vector2(-220, -110), "FRG", Color(0.95, 0.75, 0.35, 0.62), func() -> void:
		var g := get_parent()
		if g.has_method("forge_blade"):
			g.call("forge_blade"), 62)
	forge_btn.visible = false
	# Warp: only while standing at a lit pair of fires.
	warp_btn = _button(Vector2(-460, -240), "WRP", Color(1.0, 0.72, 0.3, 0.55), func() -> void:
		var g := get_parent()
		if g.has_method("warp_to_other_fire"):
			g.call("warp_to_other_fire"), 62)
	warp_btn.visible = false
	# Resin: between ATK and LOCK, clears when the pouch empties or the
	# sword leaves the hand. Amber while the coat burns.
	resin_btn = _button(Vector2(-110, -240), "RES", Color(1.0, 0.5, 0.18, 0.5), func() -> void:
		player.touch_resin(), 62)
	resin_btn.visible = false
	# Weapon art: one focus-paid flourish per weapon, top-left of the cluster.
	art_btn = _button(Vector2(-460, -340), "ART", Color(0.4, 0.6, 0.95, 0.55), func() -> void:
		player.touch_art(), 62)
	# Weapon switch: cycles SWORD -> PISTOL -> MAGIC.
	wpn_btn = _button(Vector2(-352, -352), "SWORD", Color(0.65, 0.55, 0.8, 0.55), func() -> void:
		player.touch_cycle_weapon()
		wpn_btn.text = WEAPON_LABELS[player.weapon], 62)

func _button(pos: Vector2, label: String, color: Color, action: Callable, size: int = BTN, anchor: Vector2 = Vector2(1, 1)) -> Button:
	var b := Button.new()
	b.text = label
	b.flat = false
	# absolute placement: anchor presets + manual position re-fired on every
	# viewport resize, which made buttons jump, vanish or double-fire
	b.anchor_left = anchor.x
	b.anchor_right = anchor.x
	b.anchor_top = anchor.y
	b.anchor_bottom = anchor.y
	b.offset_left = pos.x - size / 2.0
	b.offset_top = pos.y - size / 2.0
	b.offset_right = pos.x + size / 2.0
	b.offset_bottom = pos.y + size / 2.0
	b.custom_minimum_size = Vector2(size, size)
	b.add_theme_font_size_override("font_size", size / 3)
	var sb := StyleBoxFlat.new()
	sb.bg_color = color
	sb.set_corner_radius_all(size / 2)
	b.add_theme_stylebox_override("normal", sb)
	var sbp := sb.duplicate()
	sbp.bg_color = Color(color.r, color.g, color.b, 0.75)
	b.add_theme_stylebox_override("pressed", sbp)
	b.mouse_filter = Control.MOUSE_FILTER_STOP
	_btns.append(b)
	# single fire path: touch-down only (mouse emulation is disabled)
	b.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventScreenTouch and ev.pressed:
			b.add_theme_stylebox_override("normal", b.get_theme_stylebox("pressed"))
			action.call()
			get_tree().create_timer(0.12).timeout.connect(func() -> void:
				if is_instance_valid(b):
					b.remove_theme_stylebox_override("normal")))
	add_child(b)
	return b

## A button that only reports its state; guard press/release is tracked by
## finger index in _input so a slide off the button still lowers the blade.
func _hold_button(pos: Vector2, label: String, color: Color, size: int = BTN) -> Button:
	return _button(pos, label, color, func() -> void: pass, size)

func _draw_circle(c: Control, d: int, col: Color) -> void:	c.draw.connect(func() -> void:
		c.draw_circle(Vector2(d / 2.0, d / 2.0), d / 2.0, col))

func _on_cam_input(event: InputEvent) -> void:
	if player == null:
		return
	# The joystick thumb must never drag the camera, otherwise turning and
	# moving fight each other and the character moves in the wrong direction.
	var vp: Vector2 = get_viewport().get_visible_rect().size
	var in_joy_zone := func(p: Vector2) -> bool:
		return p.x < vp.x * 0.4 and p.y > vp.y * 0.5
	if event is InputEventScreenTouch:
		if event.pressed and cam_touch_index == -1 and not in_joy_zone.call(event.position):
			cam_touch_index = event.index
			cam_last = event.position
		elif not event.pressed and event.index == cam_touch_index:
			cam_touch_index = -1
	elif event is InputEventScreenDrag and event.index == cam_touch_index:
		player.touch_camera(event.relative.x, event.relative.y)
		cam_last = event.position

func _gui_input(event: InputEvent, area: Control) -> void:
	pass

func _input(event: InputEvent) -> void:
	if player == null:
		return
	# Guard is a hold: the finger that went down on GRD owns it until it lifts,
	# even if it slides off the button.
	if event is InputEventScreenTouch and guard_btn != null and guard_btn.visible:
		if event.pressed and guard_index == -1 and guard_btn.get_global_rect().has_point(event.position):
			guard_index = event.index
			player.touch_guard(true)
			return
		if not event.pressed and event.index == guard_index:
			guard_index = -1
			player.touch_guard(false)
	# Joystick touch tracking (screen bottom-left quadrant).
	if event is InputEventScreenTouch:
		var vp: Vector2 = get_viewport().get_visible_rect().size
		var in_joy_zone: bool = event.position.x < vp.x * 0.4 and event.position.y > vp.y * 0.5
		# Buttons sit beside the stick, inside that quadrant: a touch on one
		# must not also grab the stick (or the thumb sliding would move the player).
		if in_joy_zone and _hits_button(event.position):
			in_joy_zone = false
		if event.pressed and in_joy_zone and joy_touch_index == -1:
			joy_touch_index = event.index
			# The base stays where it is drawn: only the knob follows, so no
			# stray circle ever appears under the finger.
			joy_center = joy_base.global_position + Vector2(80, 80)
			joy_grab = event.position - joy_center
		elif not event.pressed and event.index == joy_touch_index:
			joy_touch_index = -1
			player.touch_move(Vector2.ZERO)
			player.touch_sprint = false
			joy_knob.position = Vector2(44, 44)
	elif event is InputEventScreenDrag and event.index == joy_touch_index:
		var v: Vector2 = (event.position - joy_grab - joy_center) / 70.0
		player.touch_move(v.limit_length(1.0))
		player.touch_sprint = v.length() > 0.92
		joy_knob.position = Vector2(44, 44) + v.limit_length(1.0) * 40.0

func _hits_button(p: Vector2) -> bool:
	for b in _btns:
		if is_instance_valid(b) and b.visible and b.get_global_rect().has_point(p):
			return true
	return false
