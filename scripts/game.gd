extends Node3D
## AVALON II — Souls-like main scene manager.
## Builds the world procedurally, owns global state (souls, game over), and UI.

const EnemyScript := preload("res://scripts/enemy.gd")
const BossScript := preload("res://scripts/boss.gd")
const BonfireScript := preload("res://scripts/bonfire.gd")
const PlayerScript := preload("res://scripts/player.gd")

var souls: int = 0
var player: CharacterBody3D
var boss: CharacterBody3D
var game_over := false

var hp_fill: ColorRect
var st_fill: ColorRect
var focus_tag: Label
var mp_fill: ColorRect
var hp_text: Label
var souls_label: Label
var weapon_label: Label
var boss_bar_bg: ColorRect
var boss_bar_fill: ColorRect
var boss_bar_title: Label
var overlay: ColorRect
var overlay_label: Label
var estus_label: Label

func _ready() -> void:
	_build_environment()
	_build_arena()
	_spawn_bonfire()
	_spawn_player()
	_spawn_enemies()
	_spawn_boss()
	_build_ui()

func add_souls(amount: int) -> void:
	souls += amount
	souls_label.text = "SOULS  %d" % souls

func report_player_death() -> void:
	if game_over:
		return
	game_over = true
	show_overlay("YOU DIED", Color(0.55, 0.08, 0.08))

func report_victory() -> void:
	if game_over:
		return
	game_over = true
	show_overlay("GREAT ENEMY FELLED", Color(0.75, 0.6, 0.2))

func show_overlay(text: String, tint: Color) -> void:
	overlay.color = Color(tint.r, tint.g, tint.b, 0.55)
	overlay.visible = true
	overlay_label.text = text
	overlay_label.add_theme_color_override("font_color", Color(0.9, 0.85, 0.8))

func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.keycode == KEY_R:
		get_tree().reload_current_scene()

# ---------------------------------------------------------------- world

func _build_environment() -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.05, 0.06, 0.12)
	sky_mat.sky_horizon_color = Color(0.22, 0.16, 0.14)
	sky_mat.ground_bottom_color = Color(0.03, 0.03, 0.05)
	sky_mat.ground_horizon_color = Color(0.15, 0.11, 0.10)
	sky.sky_material = sky_mat
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.8
	env.fog_enabled = true
	env.fog_light_color = Color(0.22, 0.20, 0.26)
	env.fog_density = 0.012
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true
	env.glow_intensity = 0.6
	we.environment = env
	add_child(we)

	var moon := DirectionalLight3D.new()
	moon.rotation_degrees = Vector3(-42, 30, 0)
	moon.light_color = Color(0.7, 0.75, 1.0)
	moon.light_energy = 0.9
	moon.shadow_enabled = true
	add_child(moon)

func _ground_material(color: Color, rough := 0.95) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rough
	m.metallic = 0.0
	return m

func _box(pos: Vector3, size: Vector3, mat: Material, parent: Node3D) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	return mi

func _build_arena() -> void:
	var root := Node3D.new()
	root.name = "World"
	add_child(root)

	var ground := MeshInstance3D.new()
	var gm := PlaneMesh.new()
	gm.size = Vector2(120, 120)
	ground.mesh = gm
	ground.material_override = _ground_material(Color(0.16, 0.15, 0.14))
	root.add_child(ground)

	var floor_body := StaticBody3D.new()
	floor_body.name = "Floor"
	var floor_shape := CollisionShape3D.new()
	var floor_box := BoxShape3D.new()
	floor_box.size = Vector3(120, 1.0, 120)
	floor_shape.shape = floor_box
	floor_shape.position.y = -0.5
	floor_body.add_child(floor_shape)
	root.add_child(floor_body)

	var stone := _ground_material(Color(0.30, 0.29, 0.28), 0.8)
	var ruin := _ground_material(Color(0.22, 0.20, 0.19), 0.9)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in 40:
		var a := TAU * float(i) / 40.0 + rng.randf_range(-0.2, 0.2)
		var r := rng.randf_range(14.0, 48.0)
		var h := rng.randf_range(2.5, 9.0)
		var sz := Vector3(rng.randf_range(1.2, 2.4), h, rng.randf_range(1.2, 2.4))
		var p := Vector3(cos(a) * r, h * 0.5, sin(a) * r)
		_box(p, sz, ruin if rng.randf() < 0.5 else stone, root)
		# static collision so the player is blocked and the C++ camera
		# occlusion raycast can pull the camera in front of the pillar
		var pb := StaticBody3D.new()
		pb.position = p
		var pshape := CollisionShape3D.new()
		var pbox := BoxShape3D.new()
		pbox.size = sz
		pshape.shape = pbox
		pb.add_child(pshape)
		root.add_child(pb)
	for i in 12:
		var a2 := TAU * float(i) / 12.0
		_box(Vector3(cos(a2) * 55.0, 3.0, sin(a2) * 55.0), Vector3(2.5, 6.0, 2.5), stone, root)

func _spawn_bonfire() -> void:
	var bonfire := Node3D.new()
	bonfire.set_script(BonfireScript)
	bonfire.position = Vector3(0, 0, -18)
	add_child(bonfire)

func _spawn_player() -> void:
	player = CharacterBody3D.new()
	player.name = "Player"
	player.set_script(PlayerScript)
	player.position = Vector3(0, 1.0, -24)
	add_child(player)
	player.died.connect(report_player_death)
	var TouchUi := preload("res://scripts/touch_ui.gd")
	var touch_layer := CanvasLayer.new()
	touch_layer.set_script(TouchUi)
	add_child(touch_layer)

func _spawn_enemies() -> void:
	var spots := [
		Vector3(-10, 1, -6), Vector3(10, 1, -6), Vector3(-16, 1, 6),
		Vector3(16, 1, 6), Vector3(0, 1, 2), Vector3(-22, 1, -18),
		Vector3(22, 1, -18), Vector3(-8, 1, 18), Vector3(8, 1, 18),
	]
	for pos in spots:
		var e := CharacterBody3D.new()
		e.set_script(EnemyScript)
		e.position = pos
		add_child(e)

func _spawn_boss() -> void:
	boss = CharacterBody3D.new()
	boss.set_script(BossScript)
	boss.position = Vector3(0, 1, 34)
	add_child(boss)
	boss.engaged.connect(_on_boss_engaged)
	boss.defeated.connect(report_victory)

func _on_boss_engaged() -> void:
	boss_bar_bg.visible = true
	boss_bar_title.visible = true

# ---------------------------------------------------------------- UI

func _build_ui() -> void:
	var ui := CanvasLayer.new()
	ui.name = "UI"
	add_child(ui)

	hp_fill = _bar(ui, Vector2(24, 22), Vector2(340, 18), Color(0.62, 0.10, 0.10))
	st_fill = _bar(ui, Vector2(24, 46), Vector2(260, 12), Color(0.35, 0.52, 0.18))
	mp_fill = _bar(ui, Vector2(24, 64), Vector2(200, 12), Color(0.22, 0.34, 0.62))
	focus_tag = Label.new()
	focus_tag.text = "FOCUS"
	focus_tag.position = Vector2(232, 58)
	focus_tag.add_theme_font_size_override("font_size", 14)
	focus_tag.add_theme_color_override("font_color", Color(0.55, 0.65, 0.95))
	ui.add_child(focus_tag)

	hp_text = Label.new()
	hp_text.position = Vector2(30, 20)
	hp_text.add_theme_font_size_override("font_size", 18)
	ui.add_child(hp_text)

	estus_label = Label.new()
	estus_label.position = Vector2(24, 84)
	estus_label.text = "ESTUS  ×3"
	estus_label.add_theme_font_size_override("font_size", 18)
	estus_label.add_theme_color_override("font_color", Color(0.95, 0.7, 0.3))
	ui.add_child(estus_label)

	souls_label = Label.new()
	souls_label.position = Vector2(24, 110)
	souls_label.text = "SOULS  0"
	souls_label.add_theme_font_size_override("font_size", 18)
	souls_label.add_theme_color_override("font_color", Color(0.9, 0.85, 0.7))
	ui.add_child(souls_label)

	weapon_label = Label.new()
	weapon_label.position = Vector2(24, 136)
	weapon_label.text = "SWORD · SPEAR · BOW · SORCERY"
	weapon_label.add_theme_font_size_override("font_size", 18)
	weapon_label.add_theme_color_override("font_color", Color(0.75, 0.72, 0.65))
	ui.add_child(weapon_label)

	boss_bar_bg = ColorRect.new()
	boss_bar_bg.color = Color(0, 0, 0, 0.55)
	boss_bar_bg.anchor_left = 0.2
	boss_bar_bg.anchor_right = 0.8
	boss_bar_bg.anchor_top = 0.88
	boss_bar_bg.anchor_bottom = 0.905
	boss_bar_bg.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	boss_bar_bg.position = Vector2(200, 620)
	boss_bar_bg.size = Vector2(880, 18)
	boss_bar_bg.visible = false
	ui.add_child(boss_bar_bg)
	boss_bar_fill = ColorRect.new()
	boss_bar_fill.color = Color(0.7, 0.15, 0.1)
	boss_bar_fill.position = Vector2(2, 2)
	boss_bar_fill.size = Vector2(876, 14)
	boss_bar_bg.add_child(boss_bar_fill)
	boss_bar_title = Label.new()
	boss_bar_title.text = "MORGOTH, HERALD OF THE ASH"
	boss_bar_title.position = Vector2(200, 592)
	boss_bar_title.add_theme_font_size_override("font_size", 15)
	boss_bar_title.visible = false
	ui.add_child(boss_bar_title)

	overlay = ColorRect.new()
	overlay.color = Color(0, 0, 0, 0)
	# full-screen: a fixed 1280x720 rect left an uncovered red strip on phones
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.visible = false
	ui.add_child(overlay)
	overlay_label = Label.new()
	overlay_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	overlay_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	overlay_label.add_theme_font_size_override("font_size", 64)
	overlay.add_child(overlay_label)

func _bar(ui: CanvasLayer, pos: Vector2, sz: Vector2, fill_color: Color) -> ColorRect:
	var bg := ColorRect.new()
	bg.color = Color(0, 0, 0, 0.55)
	bg.position = pos
	bg.size = sz
	ui.add_child(bg)
	var fill := ColorRect.new()
	fill.color = fill_color
	fill.position = Vector2(2, 2)
	fill.size = sz - Vector2(4, 4)
	bg.add_child(fill)
	return fill

var flash_t := 0.0

func _process(delta: float) -> void:
	if player == null:
		return
	var hp_ratio: float = clampf(player.hp / player.max_hp, 0.0, 1.0)
	var st_ratio: float = clampf(player.stamina / player.max_stamina, 0.0, 1.0)
	hp_fill.size.x = 336.0 * hp_ratio
	st_fill.size.x = 256.0 * st_ratio
	# warning flash when stamina empty or HP critical
	flash_t += delta * 8.0
	var pulse := 0.5 + 0.5 * sin(flash_t)
	if st_ratio <= 0.01:
		st_fill.color = Color(0.75, 0.15, 0.1).lerp(Color(0.35, 0.52, 0.18), pulse)
	else:
		st_fill.color = Color(0.35, 0.52, 0.18)
	if hp_ratio < 0.3:
		hp_fill.color = Color(0.8, 0.1, 0.08).lerp(Color(0.62, 0.18, 0.14), pulse)
	else:
		hp_fill.color = Color(0.62, 0.18, 0.14)
	var focus_ratio: float = clampf(player.mana / player.max_mana, 0.0, 1.0)
	mp_fill.size.x = 196.0 * focus_ratio
	if player.mana < player.CAST_FOCUS:
		mp_fill.color = Color(0.22, 0.34, 0.62).lerp(Color(0.6, 0.6, 0.65), pulse)
	else:
		mp_fill.color = Color(0.22, 0.34, 0.62)
	hp_text.text = "%d / %d" % [maxi(ceili(player.hp), 0), int(player.max_hp)]
	estus_label.text = "ESTUS  ×%d" % player.estus
	if boss != null:
		boss_bar_fill.size.x = 876.0 * clampf(boss.hp / boss.max_hp, 0.0, 1.0)
