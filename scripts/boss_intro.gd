extends Control
## Souls-style boss intro card: two letterbox bars slide in, the boss's name
## widens and fades in above the lower bar, then the bars retreat and leave the
## HP bar to carry the fight. Pure Control animation, and input passes through
## so the player can still roll on the first frame of the fight.

const IN_T := 0.5
const HOLD := 2.2
const OUT_T := 0.6

var _t := 0.0
var _playing := false
var _top: ColorRect
var _bottom: ColorRect
var _rule: ColorRect
var _name: Label
var _sub: Label
var _bar_px := 60.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	fit_viewport()
	get_viewport().size_changed.connect(fit_viewport)
	_top = _bar(true)
	_bottom = _bar(false)
	_rule = ColorRect.new()
	_rule.color = Color(0.62, 0.12, 0.09, 1.0)
	_rule.anchor_left = 0.5
	_rule.anchor_right = 0.5
	_rule.anchor_top = 1.0
	_rule.anchor_bottom = 1.0
	_rule.offset_left = -150
	_rule.offset_right = 150
	_rule.offset_top = -96
	_rule.offset_bottom = -94
	_rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_rule)
	_name = Label.new()
	_name.anchor_left = 0.0
	_name.anchor_right = 1.0
	_name.anchor_top = 1.0
	_name.anchor_bottom = 1.0
	_name.offset_top = -88
	_name.offset_bottom = -52
	_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_name.add_theme_font_size_override("font_size", 30)
	_name.add_theme_color_override("font_color", Color(0.93, 0.88, 0.76))
	_name.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	_name.add_theme_constant_override("outline_size", 6)
	_name.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_name)
	_sub = Label.new()
	_sub.anchor_left = 0.0
	_sub.anchor_right = 1.0
	_sub.anchor_top = 1.0
	_sub.anchor_bottom = 1.0
	_sub.offset_top = -50
	_sub.offset_bottom = -30
	_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sub.add_theme_font_size_override("font_size", 13)
	_sub.add_theme_color_override("font_color", Color(0.72, 0.6, 0.5))
	_sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_sub)

## A Control under a CanvasLayer keeps its own rect, so take the viewport's.
func fit_viewport() -> void:
	position = Vector2.ZERO
	size = get_viewport().get_visible_rect().size
	if _playing:
		_apply(_t)

func _bar(top: bool) -> ColorRect:
	var r := ColorRect.new()
	r.color = Color(0, 0, 0, 1)
	r.anchor_left = 0.0
	r.anchor_right = 1.0
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if top:
		r.anchor_top = 0.0
		r.anchor_bottom = 0.0
	else:
		r.anchor_top = 1.0
		r.anchor_bottom = 1.0
	add_child(r)
	return r

## Start the card for a named boss. Safe to call again: it restarts.
func play(boss_name: String, subtitle := "زعيم الساحة") -> void:
	_name.text = boss_name
	_sub.text = subtitle
	_t = 0.0
	_playing = true
	visible = true
	_apply(0.0)

## Tear the card down right away (boss died or the run ended mid-intro).
func finish_now() -> void:
	_playing = false
	visible = false

func is_playing() -> bool:
	return _playing

## 0 → 1 bar extension, for checks and for the last frame of the out phase.
func bar_ratio() -> float:
	if not visible:
		return 0.0
	return _bar_px / 200.0

func name_alpha() -> float:
	return _name.modulate.a

func _process(delta: float) -> void:
	if not _playing:
		return
	_t += delta
	_apply(_t)
	if _t >= IN_T + HOLD + OUT_T:
		finish_now()

func _apply(t: float) -> void:
	var grow := clampf(t / IN_T, 0.0, 1.0)
	grow = 1.0 - pow(1.0 - grow, 3.0)
	var shrink := clampf((t - IN_T - HOLD) / OUT_T, 0.0, 1.0)
	shrink = shrink * shrink
	var span := grow * (1.0 - shrink)
	var vh := maxf(size.y, 1.0)
	_bar_px = vh * 0.11 * span
	_top.offset_bottom = _bar_px
	_bottom.offset_top = vh - _bar_px
	# Name holds through the middle, then lifts away half a beat faster.
	var name_a := grow * (1.0 - clampf((t - IN_T - HOLD) / (OUT_T * 0.7), 0.0, 1.0))
	_name.modulate.a = name_a
	_sub.modulate.a = name_a * 0.9
	_rule.modulate.a = name_a
