extends Node3D
## AVALON II — Souls-like main scene manager.
## Builds the world procedurally, owns global state (souls, game over), and UI.

const EnemyScript := preload("res://scripts/enemy.gd")
const BossScript := preload("res://scripts/boss.gd")
const BonfireScript := preload("res://scripts/bonfire.gd")
const PlayerScript := preload("res://scripts/player.gd")
const WorldMapScript := preload("res://scripts/world_map.gd")
const OpenWorldScript := preload("res://scripts/open_world.gd")
const BiomeBuild := preload("res://scripts/biome_build.gd")
const QuestScript := preload("res://scripts/quests.gd")
const LootScript := preload("res://scripts/loot.gd")
const StatScript := preload("res://scripts/stats.gd")
const StatPanelScript := preload("res://scripts/stat_panel.gd")
const SkillScript := preload("res://scripts/skill_tree.gd")
const SkillPanelScript := preload("res://scripts/skill_panel.gd")
const ReticleScript := preload("res://scripts/lock_reticle.gd")
const MimicScript := preload("res://scripts/mimic.gd")
const Talismans := preload("res://scripts/talismans.gd")
const RingRelicScript := preload("res://scripts/ring_relic.gd")
const TalismanPanelScript := preload("res://scripts/talisman_panel.gd")

const EnemyScene := preload("res://scenes/enemy.tscn")
const DamageScene := preload("res://scenes/damage_number.tscn")
const ProjectileScene := preload("res://scenes/projectile.tscn")
const DebrisScene := preload("res://scenes/debris.tscn")
const DustScene := preload("res://scenes/dust_puff.tscn")

## Exponential fog density: ~5% of the scene is still visible at 3 / density metres.
const FOG_DENSITY := 0.07
## Estus carried after a chest that tops the flask up; the bonfire restocks to
## the cap this run has kindled up to.
const MAX_ESTUS := 5
## Kindling the bonfire burns souls to raise the flask cap: +1 charge a burn,
## three burns, dearer each time. The flame pays for the next one in the HUD.
const KINDLE_COSTS := [300, 700, 1400]
## Hollowing: every death deepens the curse — 5 HP off the cap each time, at
## most 6 (30). A bonfire prayer buys all of it back, 120 souls per hollow.
const MAX_HOLLOW := 6
const HOLLOW_HP := 5.0
const HUMANITY_COST := 120
const BASE_ESTUS := 3
## Pine resin pouch cap: resin is a rare chest find, not a shop item.
const MAX_RESIN := 9
## Blade reinforcement: bone shards off the skeletons are burnt into the sword
## at the fire, five levels, dearer each time. The blade keeps the level for
## good — death only takes souls, never the forging.
const BLADE_SHARDS := [1, 2, 2, 3, 4]

var souls: int = 0
var loot_rng := RandomNumberGenerator.new()
var city_entered := false
var upgrades := 0
## Mimic: the desert chest that bites. Once killed it stays dead in the save.
var mimic: Node3D
var mimic_dead := false
## Character sheet: six stats, the soul cost curve and the update panel.
var stats: RefCounted
var stat_panel: Control
var skill_btn: Button
var talisman_btn: Button
## Skill tree: four branches bought with souls, paid per use in FOCUS.
var skills: RefCounted
var skill_panel: Control
## Talismans: rings found around the world, one worn at a time. Saved by id.
var rings_found: Array = []
var ring_equipped := ""
var ring_relics: Dictionary = {}
var talisman_panel: Control
var secret_room := Vector3.ZERO
var world_info: Dictionary = {}
## Anchors the objective needle points at; filled when the biomes are built.
var lich_pos := Vector3(120.0, 0.0, 0.0)
var city_pos := Vector3(300.0, 0.0, 0.0)
var enemy_pool: Node
var label_pool: Node
var proj_pool: Node
var debris_pool: Node
var dust_pool: Node
var hitbox_pool: Node
var reaper: Node
var hit_ledger: Node
var world: Node3D
var open_world: Node3D
var fx: Node3D
var fog: Node3D
var moon_light: DirectionalLight3D
var world_env: Environment
var pause_box: VBoxContainer
var probe_grid: Node
var probe_light: OmniLight3D
var _dyn_scale := 1.0
var _fps_avg := 60.0
var _stream_t := 0.0
var quests: Node
var player: CharacterBody3D
var boss: CharacterBody3D
var game_over := false
## Bonfire state: how many times the flame has been kindled this run.
var kindles := 0
var bonfire: Node3D
## The far fire: a second bonfire out in the open world, past the dungeon exit.
## Both fires rest, kindle and forge; once seen, they can be warped between.
var far_fire: Node3D
var far_fire_found := false
var bonfires: Array = []
var kindle_prompt: Label
var warp_prompt: Label
## Hollowing state: how deep the curse has bitten this run, and its HUD line.
var hollows := 0
var hollow_prompt: Label
## Bone shards carried: the currency the forge takes, never the shop.
var shards := 0
var shards_label: Label
var forge_prompt: Label
## Estus shards taken from the hidden alcove: each one a permanent fourth,
## fifth... charge on top of the flame's kindling.
var estus_shards := 0
## The lie in the maze has already fallen this run: no wall on the reload.
var secret_open := false
var secret_wall: Node3D
var secret_cache: Area3D
var secret_taken := false

var hp_fill: ColorRect
var st_fill: ColorRect
var bleed_fill: ColorRect
var bleed_bg: ColorRect
var focus_tag: Label
var mp_fill: ColorRect
var hp_text: Label
var souls_label: Label
var weapon_label: Label
var quality_btn: Button
var fps_btn: Button
var fog_btn: Button
var glow_btn: Button
var shadow_btn: Button
var enemy_btn: Button
var volume_btn: Button
var warn_rect: ColorRect
var upgrade_btn: Button
var fps_label: Label
## Isolation switches for finding a frame-rate killer on the phone: each one
## turns a single expensive pass off so the player can watch the FPS counter.
var iso_fog := true
var iso_glow := true
var iso_shadow := true
var iso_enemy := true
var boss_bar_bg: ColorRect
var target_bar_bg: ColorRect
var target_bar_fill: ColorRect
var target_label: Label
var lock_reticle
var boss_bar_fill: ColorRect
var boss_bar_title: Label
var boss_intro: Control
var overlay: ColorRect
var overlay_label: Label
var estus_label: Label
var resin_label: Label
var pause_panel: Control
var ui_font: FontFile
## Title screen state: the game holds still behind the menu until PLAY, and the
## settings rows there mirror the pause menu's (same values, two places).
var start_panel: Control
var play_btn: Button
var start_save_btn: Button
var start_load_btn: Button
var s_quality_btn: Button
var s_fps_btn: Button
var s_volume_btn: Button
var s_fog_btn: Button
var s_glow_btn: Button
var s_shadow_btn: Button
var s_enemy_btn: Button
var started := false
var boss_defeated := false
func enemy_spots() -> Array:
	return world_info.get("enemy_spots", [])

const ENEMY_SPOTS := [
	Vector3(-10, 1, -6), Vector3(10, 1, -6), Vector3(-16, 1, 6),
	Vector3(16, 1, 6), Vector3(0, 1, 2), Vector3(-22, 1, -18),
	Vector3(22, 1, -18), Vector3(-8, 1, 18), Vector3(8, 1, 18),
]

## One bestiary species per spawn point. The dungeon is a prison and its whole
## garrison is the KayKit skeleton family (warrior / minion / mage), because
## those are the only rigs in the pack with a full clip set: walk, run, three
## attacks, hit, dodge, awaken and death. The chibi cyclops and cthulhu that
## used to stand here read as blown-up toys next to them, so they are gone.
const SPECIES_SPOTS := [
	"skeleton", "minion", "skeleton", "minion", "minion",
	"skeleton", "minion", "skeleton", "minion",
]

## Out in the open world, beyond the training maze: bigger things live there.
## These used to sit at x 84..120 (inside the maze footprint, so the first
## "skeleton" you met was a cartoon cactus) and then at x 146..158, which is
## past the edge of the terrain collider: the only ground out there is the
## desert in front of the maze, so that is where they stand now.
const WILD_SPOTS := [
	Vector3(50, 0, -20), Vector3(50, 0, 0), Vector3(50, 0, 20),
	Vector3(50, 0, 40), Vector3(40, 0, 60), Vector3(30, 0, 80),
]
const WILD_SPECIES := ["wolf", "fox", "boar", "bear", "tiger", "spider"]

func _ready() -> void:
	# Interpolation is opt-in per subtree: only the player (and its camera) turns it
	# back ON. Everything else here is moved from _process or tweens, which would
	# fight the interpolator.
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	loot_rng.randomize()
	stats = StatScript.new()
	skills = SkillScript.new()
	_build_environment()
	_build_pooling()
	_build_arena()
	_spawn_bonfire()
	_spawn_player()
	if player != null and player.has_method("prewarm_fx"):
		player.prewarm_fx()
	_spawn_enemies()
	_spawn_boss()
	_spawn_treasure()
	_spawn_mimic()
	_build_ui()
	_build_vignette()
	if Quality != null and player != null and player.camera != null:
		Quality.bind(moon_light, player.camera, fog)
	# Nothing moves until PLAY: the title screen is up and the tree is paused
	# behind it. AVALON_AUTOPLAY=1 skips it for headless probes.
	if OS.get_environment("AVALON_AUTOPLAY") != "":
		_start_run()
	else:
		get_tree().paused = true

## Dark borders: one static texture over the whole screen, no per-frame cost and
## it ignores touch so it never swallows a tap meant for the controls.
func _build_vignette() -> void:
	var layer := CanvasLayer.new()
	layer.name = "VignetteLayer"
	layer.layer = 2
	add_child(layer)
	var grad := Gradient.new()
	grad.set_color(0, Color(0, 0, 0, 0.0))
	grad.set_color(1, Color(0.0, 0.0, 0.01, 0.82))
	grad.add_point(0.55, Color(0, 0, 0, 0.0))
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.05, 1.05)
	tex.width = 128
	tex.height = 128
	var rect := TextureRect.new()
	rect.name = "Vignette"
	rect.texture = tex
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_SCALE
	rect.anchor_right = 1.0
	rect.anchor_bottom = 1.0
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# A red breath when the bar is empty, so a player knows why the swing did
	# not come out without having to look away from the fight.
	warn_rect = ColorRect.new()
	warn_rect.name = "WarnRect"
	warn_rect.color = Color(0.65, 0.06, 0.05, 0.0)
	warn_rect.anchor_right = 1.0
	warn_rect.anchor_bottom = 1.0
	warn_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(warn_rect)
	layer.add_child(rect)

## C++ side of memory management: pooling, batched freeing, struct hit ledger.
func _build_pooling() -> void:
	reaper = ClassDB.instantiate("DeferredReaper")
	reaper.name = "Reaper"
	reaper.set_per_frame(2)
	add_child(reaper)

	_make_audio()
	get_tree().create_timer(1.2).timeout.connect(func() -> void:
		_toast_line("اسحب الشاشة لتدوير الكاميرا — LOCK يثبّت الهدف"))
	hit_ledger = ClassDB.instantiate("HitLedger")
	hit_ledger.name = "HitLedger"
	add_child(hit_ledger)

	enemy_pool = ClassDB.instantiate("NodePool")
	enemy_pool.name = "EnemyPool"
	add_child(enemy_pool)
	enemy_pool.configure(EnemyScene, enemy_spots().size() + 40)

	probe_grid = ClassDB.instantiate("LightProbeGrid")
	probe_grid.name = "LightProbes"
	add_child(probe_grid)

	label_pool = ClassDB.instantiate("NodePool")
	label_pool.name = "DamagePool"
	add_child(label_pool)
	label_pool.configure(DamageScene, 10)

	proj_pool = ClassDB.instantiate("NodePool")
	proj_pool.name = "ProjectilePool"
	add_child(proj_pool)
	proj_pool.configure(ProjectileScene, 6)

	hitbox_pool = ClassDB.instantiate("HitboxPool")
	hitbox_pool.name = "Hitboxes"
	add_child(hitbox_pool)

	debris_pool = ClassDB.instantiate("NodePool")
	debris_pool.name = "DebrisPool"
	add_child(debris_pool)
	debris_pool.configure(DebrisScene, 9)

	dust_pool = ClassDB.instantiate("NodePool")
	dust_pool.name = "DustPool"
	add_child(dust_pool)
	dust_pool.configure(DustScene, 12)

## One pooled number per target per frame; hits were merged in C++.
func _flush_hits() -> void:
	_stream_t += get_process_delta_time()
	if _stream_t > 0.25 and world != null and player != null:
		_stream_t = 0.0
		world.stream_update(player.global_position)
		if player.camera != null:
			world.update_visibility(player.camera.global_position)
		_update_light_shadows()
	if fog != null and player != null:
		fog.global_position = Vector3(player.global_position.x, 0.0, player.global_position.z)
	if hit_ledger == null:
		return
	for hit in hit_ledger.flush():
		var target = hit[0]
		if is_instance_valid(target):
			show_damage(target.global_position, hit[1], hit[2])
func show_damage(at: Vector3, amount: float, heavy: bool) -> void:
	var label: Label3D = label_pool.acquire()
	if label == null:
		return
	label.pool = label_pool
	label.global_position = at + Vector3(randf_range(-0.3, 0.3), 1.9, randf_range(-0.3, 0.3))
	label.setup(amount, heavy)

## A knight finished its death fade: park it in the pool for the next rest.
func release_enemy(enemy: Node) -> void:
	if enemy_pool != null and is_instance_valid(enemy):
		enemy_pool.release(enemy)

const SaveGame := preload("res://scripts/save_game.gd")
const AudioScript := preload("res://scripts/audio.gd")


var audio: Node


func _make_audio() -> void:
	audio = AudioScript.new()
	audio.name = "Audio"
	add_child(audio)
	audio.add_to_group("audio")


func save_run() -> bool:
	return SaveGame.save_game(self)


func load_run() -> bool:
	return SaveGame.load_game(self)


func refresh_souls() -> void:
	if souls_label != null:
		souls_label.text = "SOULS  %d" % souls


func add_souls(amount: int, bonus := true) -> void:
	if bonus and amount > 0:
		amount = int(round(float(amount) * Talismans.scale(ring_equipped, "souls")))
	souls += amount
	souls_label.text = "SOULS  %d" % souls

## The flask cap this run carries: three charges, plus one for every kindling,
## plus every Estus shard pulled out of a hidden alcove.
func flask_cap() -> int:
	return BASE_ESTUS + kindles + estus_shards

## Souls the next kindling costs, or -1 when the flame will take no more.
func kindle_cost() -> int:
	if kindles >= KINDLE_COSTS.size():
		return -1
	return int(KINDLE_COSTS[kindles])

## Standing at any fire with the world running — the prompt is worth showing.
## Returns the fire the player is at, or null out in the world.
func near_bonfire() -> bool:
	return _fire_in_reach() != null

func _fire_in_reach() -> Node3D:
	if player == null or game_over or get_tree().paused:
		return null
	for fire in bonfires:
		if fire == null or not is_instance_valid(fire):
			continue
		var d: Vector3 = fire.global_position - player.global_position
		d.y = 0.0
		if d.length() < 4.5:
			return fire
	return null

## The burn is offered only when the fire can still grow and the souls are in hand.
func kindle_offer() -> bool:
	var cost := kindle_cost()
	return cost >= 0 and souls >= cost and near_bonfire()

## Kindle the flame: souls in, one more Estus charge, the fire flares and the
## run is written to disk (the new cap has to survive the app dying).
func kindle() -> bool:
	var cost := kindle_cost()
	if not near_bonfire() or cost < 0 or souls < cost:
		return false
	souls -= cost
	refresh_souls()
	kindles += 1
	player.set("estus_max", flask_cap())
	player.set("estus", flask_cap())
	var fire := _fire_in_reach()
	if fire != null and fire.has_method("flare"):
		fire.flare()
	_toast_line("اللهب يقوى — ESTUS ×%d" % flask_cap())
	save_run()
	return true

## The curse deepens on death and clamps at its floor; the cut lands on the
## live player so the bar never lies.
func set_hollows(n: int) -> void:
	hollows = clampi(n, 0, MAX_HOLLOW)
	if player != null and player.has_method("set_hollow_cut"):
		player.set_hollow_cut(float(hollows) * HOLLOW_HP)

## Souls the prayer costs, or -1 when there is no humanity left to buy back.
func hollow_cost() -> int:
	if hollows <= 0:
		return -1
	return HUMANITY_COST * hollows

## The prayer: at a fire, souls in, the whole cap returned.
func restore_humanity() -> bool:
	var cost := hollow_cost()
	if not near_bonfire() or cost < 0 or souls < cost:
		return false
	souls -= cost
	refresh_souls()
	set_hollows(0)
	return true

func _update_hollow_prompt() -> void:
	if hollow_prompt == null:
		return
	var cost := hollow_cost()
	if not near_bonfire() or cost < 0:
		hollow_prompt.visible = false
		return
	var taken := int(float(hollows) * HOLLOW_HP)
	if souls >= cost:
		hollow_prompt.text = "H — استرجع إنسانيتك بـ%d روحًا · +%d صحة قصوى" % [cost, taken]
		hollow_prompt.add_theme_color_override("font_color", Color(0.78, 0.88, 1.0))
	else:
		hollow_prompt.text = "اللعنة ابتلعت %d من صحتك — استرجعها بـ%d روحًا، لديك %d" % [taken, cost, souls]
		hollow_prompt.add_theme_color_override("font_color", Color(0.7, 0.66, 0.58))
	hollow_prompt.visible = true

func _update_kindle_prompt() -> void:
	if kindle_prompt == null:
		return
	if not near_bonfire():
		kindle_prompt.visible = false
		return
	var cost := kindle_cost()
	if cost < 0:
		kindle_prompt.text = "اللهب في أقصى قوته · ESTUS ×%d" % flask_cap()
	elif souls >= cost:
		kindle_prompt.text = "K — احرق %d روحًا · ESTUS ×%d ← ×%d" % [cost, flask_cap(), flask_cap() + 1]
	else:
		kindle_prompt.text = "تحتاج %d روحًا لتقوية اللهب — لديك %d" % [cost, souls]
	kindle_prompt.visible = true

## Shards the next level of the blade costs, or -1 once it is at its edge.
func blade_cost() -> int:
	if player == null or bool(player.call("blade_maxed")):
		return -1
	return int(BLADE_SHARDS[int(player.get("blade_level"))])

func refresh_shards() -> void:
	if shards_label == null:
		return
	shards_label.text = "SHARDS  %d" % shards
	shards_label.visible = shards > 0

## Every skeleton leaves a bone shard a little under half the time, two from an
## elite; the fire brings them back, so the forge is a matter of patience.
func grant_shard(n: int) -> void:
	if n <= 0:
		return
	shards += n
	refresh_shards()
	_update_forge_prompt()
	_toast_line("شظية عظم +%d ×%d" % [n, shards])

func forge_offer() -> bool:
	var cost := blade_cost()
	return cost >= 0 and shards >= cost and near_bonfire()

## Burn shards into the blade at the fire: one level, then the run is written.
func forge_blade() -> bool:
	var cost := blade_cost()
	if not near_bonfire() or cost < 0 or shards < cost:
		return false
	shards -= cost
	refresh_shards()
	player.set("blade_level", int(player.get("blade_level")) + 1)
	var level := int(player.get("blade_level"))
	var fire2 := _fire_in_reach()
	if fire2 != null and fire2.has_method("flare"):
		fire2.flare()
	var tip: Node3D = player.get("weapon_tip") as Node3D
	if tip != null and player.has_method("hit_sparks"):
		player.call("hit_sparks", tip.global_position, Color(1.0, 0.78, 0.4))
	_toast_line("النصل صار +%d — ضرره +%d%%" % [level, int(round(100.0 * 0.08 * float(level)))])
	_update_forge_prompt()
	save_run()
	return true

func _update_forge_prompt() -> void:
	if forge_prompt == null:
		return
	if not near_bonfire():
		forge_prompt.visible = false
		return
	var cost := blade_cost()
	if cost < 0:
		forge_prompt.text = "النصل في أقصى حدّه · +%d" % int(player.get("blade_level"))
		forge_prompt.add_theme_color_override("font_color", Color(0.8, 0.74, 0.6))
	elif shards >= cost:
		var cost_text := "شظية واحدة" if cost == 1 else ("شظيتين" if cost == 2 else "%d شظايا" % cost)
		forge_prompt.text = "G — اشحذ النصل بـ%s · +%d ← +%d" % [cost_text, int(player.get("blade_level")), int(player.get("blade_level")) + 1]
		forge_prompt.add_theme_color_override("font_color", Color(0.92, 0.8, 0.55))
	else:
		var need_text := "شظية عظم واحدة" if cost == 1 else ("شظيتَي عظم" if cost == 2 else "%d شظايا عظم" % cost)
		forge_prompt.text = "الشحذ يحتاج %s — لديك %d" % [need_text, shards]
		forge_prompt.add_theme_color_override("font_color", Color(0.7, 0.66, 0.58))
	forge_prompt.visible = true

func report_player_death() -> void:
	if game_over:
		return
	game_over = true
	set_hollows(hollows + 1)
	show_overlay("YOU DIED", Color(0.55, 0.08, 0.08))
	if boss_intro != null:
		boss_intro.finish_now()
	# let the death animation finish before freezing the world behind the menu
	await get_tree().create_timer(1.5).timeout
	_drop_souls()
	_show_restart(true)

## A dead player is lying on the floor with nothing to press: offer the way
## back instead of leaving them there. With bloodstain=true the menu also
## offers the walk back to the bonfire, keeping the dropped souls alive.
func _show_restart(bloodstain := false, victory := false) -> void:
	if pause_panel == null:
		call_deferred("_show_restart", bloodstain, victory)
		return
	pause_panel.visible = true
	get_tree().paused = true
	var box: VBoxContainer = pause_box
	var has_return := false
	for c in box.get_children():
		if c.has_meta("resume"):
			c.visible = false
		elif c.has_meta("victory"):
			c.visible = victory
		elif c.has_meta("title"):
			c.text = "لقد متّ" if bloodstain else ("النصر" if victory else "إيقاف مؤقت")
		elif c.has_meta("return"):
			has_return = true
			c.visible = bloodstain
	if bloodstain and not has_return:
		var back := _menu_button("العودة إلى النار", Color(0.35, 0.3, 0.2, 0.9), _respawn)
		back.set_meta("return", true)
		box.add_child(back)

## Souls belong where the player fell: pile them into an orb at the death
## spot, empty the counter, and let the walk back earn them again.
func _drop_souls() -> void:
	# A new death replaces the old pile (even when this run carried nothing), so
	# bloodstains never stack into a second payable orb.
	for orb in get_tree().get_nodes_in_group("soul_orbs"):
		orb.queue_free()
	if souls <= 0 or player == null:
		return
	var orb := Area3D.new()
	orb.set_script(preload("res://scripts/soul_orb.gd"))
	orb.amount = souls
	add_child(orb)
	orb.global_position = player.global_position + Vector3(0, 0.2, 0)
	souls = 0
	souls_label.text = "SOULS  0"

## Bonfire respawn: resources back, world (minus the orb) untouched.
func _respawn() -> void:
	get_tree().paused = false
	overlay.visible = false
	game_over = false
	pause_panel.visible = false
	var box: VBoxContainer = pause_box
	for c in box.get_children():
		if c.has_meta("resume"):
			c.visible = true
		elif c.has_meta("victory"):
			c.visible = false
		elif c.has_meta("return"):
			c.visible = false
		elif c.has_meta("title"):
			c.text = "إيقاف مؤقت"
	player.revive(world_info.get("bonfire", Vector3(0, 1, -18)) + Vector3(0, 1.0, 2.0))
	_respawn_enemies()
	if boss_defeated:
		return
	if boss == null or not is_instance_valid(boss) or boss.state == "dead":
		boss = CharacterBody3D.new()
		boss.set_script(BossScript)
		boss.position = world_info.get("boss", Vector3(0, 1, 34)) + Vector3(0, 1.0, 0)
		add_child(boss)
		boss.engaged.connect(_on_boss_engaged)
		boss.defeated.connect(report_victory)

func report_victory() -> void:
	if game_over:
		return
	game_over = true
	boss_defeated = true
	# The victory overlay freezes the HUD update, so drop the bar here too.
	boss_bar_bg.visible = false
	boss_bar_title.visible = false
	if boss_intro != null:
		boss_intro.finish_now()
	if quests != null:
		quests.on_boss()
	show_overlay("GREAT ENEMY FELLED", Color(0.75, 0.6, 0.2))
	_show_restart(false, true)

func show_overlay(text: String, tint: Color) -> void:
	overlay.color = Color(tint.r, tint.g, tint.b, 0.55)
	overlay.visible = true
	overlay_label.text = text
	overlay_label.add_theme_color_override("font_color", Color(0.9, 0.85, 0.8))

func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.keycode == KEY_R:
		get_tree().reload_current_scene()
	if event is InputEventKey and event.pressed and event.keycode == KEY_K:
		kindle()
	if event is InputEventKey and event.pressed and event.keycode == KEY_G:
		forge_blade()
	elif event is InputEventKey and event.pressed and event.keycode == KEY_X:
		warp_to_other_fire()
	elif event is InputEventKey and event.pressed and event.keycode == KEY_H:
		restore_humanity()

# ---------------------------------------------------------------- world

## Fake volumetric fog: two flat layers that follow the player, sampling one
## packed texture (R falloff, G grain, B banding) in a mediump shader.
func _build_fog() -> void:
	var shader: Shader = load("res://shaders/fog_layer.gdshader")
	var packed: Texture2D = load("res://assets/fx/packed_channels.png")
	fog = Node3D.new()
	fog.name = "Fog"
	add_child(fog)
	for i in 2:
		var quad := QuadMesh.new()
		quad.size = Vector2(44.0 - i * 10.0, 44.0 - i * 10.0)
		quad.orientation = PlaneMesh.FACE_Y
		var mi := MeshInstance3D.new()
		mi.mesh = quad
		var mat := ShaderMaterial.new()
		mat.shader = shader
		mat.set_shader_parameter("packed", packed)
		mat.set_shader_parameter("tint", Color(0.3, 0.34, 0.46))
		mat.set_shader_parameter("density", 0.15 + i * 0.06)
		mat.set_shader_parameter("drift_speed", 0.012 + i * 0.008)
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.position = Vector3(0, 0.6 + i * 1.1, 0)
		fog.add_child(mi)

## Dynamic resolution: drop the 3D scale a little when frame rate sags in
## combat, restore it when the scene calms down.
func _update_dynamic_resolution(delta: float) -> void:
	var fps := float(Engine.get_frames_per_second())
	_fps_avg = lerpf(_fps_avg, fps, clampf(delta * 3.0, 0.0, 1.0))
	var want := _dyn_scale
	if _fps_avg < 48.0:
		want = maxf(0.65, _dyn_scale - 0.04)
	elif _fps_avg > 57.0:
		want = minf(1.0, _dyn_scale + 0.02)
	if absf(want - _dyn_scale) > 0.001:
		_dyn_scale = want
		get_viewport().scaling_3d_scale = _dyn_scale

func _build_environment() -> void:
	_build_fog()
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.012, 0.014, 0.028)
	sky_mat.sky_horizon_color = Color(0.055, 0.048, 0.058)
	sky_mat.ground_bottom_color = Color(0.010, 0.010, 0.016)
	sky_mat.ground_horizon_color = Color(0.045, 0.038, 0.042)
	sky.sky_material = sky_mat
	env.sky = sky
	# A flat colour, not the sky: the sky is almost black, so sampling it for
	# ambient left every wall and house at 0. This keeps the dark mood but makes
	# the town and the maze readable.
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.42, 0.46, 0.62)
	env.ambient_light_energy = 0.62
	env.fog_enabled = true
	# Thick fog on purpose: everything past ~18 m fades into the fog colour and
	# the sky is fogged too, so the far distance reads as a wall of mist.
	env.fog_light_color = Color(0.045, 0.050, 0.065)
	env.fog_density = FOG_DENSITY
	env.fog_sky_affect = 1.0
	env.fog_aerial_perspective = 0.0
	# (glow stays light: it is a full-screen pass on a phone)
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 0.88
	env.adjustment_enabled = true
	env.adjustment_saturation = 0.68
	env.adjustment_contrast = 1.16
	env.glow_enabled = true
	env.glow_intensity = 0.24
	env.glow_hdr_threshold = 1.35
	env.glow_bloom = 0.0
	we.environment = env
	world_env = env
	add_child(we)

	var moon := DirectionalLight3D.new()
	moon.rotation_degrees = Vector3(-42, 30, 0)
	moon.light_color = Color(0.52, 0.63, 0.95)
	moon.light_energy = 0.85
	moon.shadow_enabled = true
	# one cascade instead of four, and no shadows past 20 m: the mobile way
	moon.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	moon.directional_shadow_max_distance = 20.0
	moon.shadow_bias = 0.04
	moon.shadow_normal_bias = 1.2
	moon.shadow_blur = 1.5
	add_child(moon)
	moon_light = moon

## Shadow distance culling: only the two nearest torches may cast shadows,
## and never past 15 m. Everything else keeps its cheap blob shadow.
func _update_light_shadows() -> void:
	if player == null or world == null:
		return
	var lights: Array = world.torch_lights()
	if probe_grid != null and probe_light != null:
		probe_grid.clear_probes()
		for light in lights:
			probe_grid.add_probe(light.global_position, light.light_color, light.light_energy)
		var at: Vector3 = player.global_position + Vector3(0, 1.0, 0)
		probe_light.light_color = probe_grid.sample(at)
		probe_light.light_energy = probe_grid.sample_energy(at) * 0.8
	lights.sort_custom(func(a, b) -> bool:
		return a.global_position.distance_to(player.global_position) < b.global_position.distance_to(player.global_position))
	for i in lights.size():
		var light: OmniLight3D = lights[i]
		var d: float = light.global_position.distance_to(player.global_position)
		light.shadow_enabled = i < 2 and d < 15.0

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
	world = Node3D.new()
	world.name = "World"
	world.set_script(WorldMapScript)
	add_child(world)
	world_info = world.build()
	world.set_reaper(reaper)

	open_world = Node3D.new()
	open_world.name = "OpenWorld"
	open_world.set_script(OpenWorldScript)
	add_child(open_world)

	fx = Node3D.new()
	fx.name = "CombatFX"
	fx.set_script(preload("res://scripts/hit_fx.gd"))
	add_child(fx)

func _spawn_bonfire() -> void:
	bonfire = _make_fire(world_info.get("bonfire", Vector3(0, 0, -18)) + Vector3(0, 0.2, 0), "Bonfire")
	far_fire = _make_fire(Vector3(72.0, 0.0, 14.0), "Bonfire2")
	# Dark until first found: the open-world fire starts unlit.
	var fl = far_fire.get("flames")
	if fl != null:
		fl.emitting = false
	var li = far_fire.get("light")
	if li != null:
		li.light_energy = 0.0

func _make_fire(pos: Vector3, fire_name: String) -> Node3D:
	var fire := Node3D.new()
	fire.set_script(BonfireScript)
	fire.name = fire_name
	fire.position = pos
	add_child(fire)
	bonfires.append(fire)
	return fire

## The warp: at either fire, X (or the WRP button) carries you to the other
## one. The destination fire does the rest itself — full bars, flask, world
## back, run saved — and the warp only exists once the far fire has been seen.
func warp_offer() -> bool:
	return far_fire_found and _fire_in_reach() != null

func warp_to_other_fire() -> bool:
	if not warp_offer():
		return false
	var here := _fire_in_reach()
	var target: Node3D = far_fire if here == bonfire else bonfire
	player.global_position = target.global_position + Vector3(0, 1.0, 2.2)
	player.velocity = Vector3.ZERO
	target.call("flare")
	player.call("clear_bleed")
	_toast_line("انتقلت إلى النار الأخرى — العالم عاد والحقيّ ممتلئ")
	return true

## The far fire stays dark until the player walks up to it for the first time.
var _check_far_fire_t := 0.0

func _check_far_fire(delta: float) -> void:
	if far_fire_found or far_fire == null or player == null:
		return
	_check_far_fire_t += delta
	if _check_far_fire_t < 0.4:
		return
	_check_far_fire_t = 0.0
	var d: Vector3 = far_fire.global_position - player.global_position
	d.y = 0.0
	if d.length() < 7.0:
		far_fire_found = true
		var fl = far_fire.get("flames")
		if fl != null:
			fl.emitting = true
		far_fire.call("flare")
		_toast_line("نار جديدة اشتعلت — يمكنك الآن الانتقال بين النارين (X)")
		save_run()

func _update_warp_prompt() -> void:
	if warp_prompt == null:
		return
	if _fire_in_reach() == null:
		warp_prompt.visible = false
		return
	if not far_fire_found:
		warp_prompt.text = "نار مهجورة — اقترب منها لتُضاء"
		warp_prompt.visible = true
		return
	warp_prompt.text = "X — انتقل إلى النار الأخرى · العالم يعود والحقيّ ممتلئ"
	warp_prompt.visible = true

func _spawn_player() -> void:
	player = CharacterBody3D.new()
	player.name = "Player"
	player.set_script(PlayerScript)
	player.position = world_info.get("spawn", Vector3(0, 1, -24)) + Vector3(0, 1.0, 0)
	add_child(player)
	probe_light = OmniLight3D.new()
	probe_light.name = "ProbeLight"
	probe_light.omni_range = 4.0
	probe_light.light_energy = 0.0
	probe_light.shadow_enabled = false
	probe_light.position = Vector3(0, 1.0, 0)
	player.add_child(probe_light)
	player.died.connect(report_player_death)
	player.connect("bled", _on_bled)
	player.set("estus_max", flask_cap())
	player.set("estus", flask_cap())
	if stats != null:
		player.bonus_hp = 10.0 * upgrades
		player.bind_stats(stats)
	if skills != null:
		player.bind_skills(skills)
	if open_world != null:
		open_world.setup(player)
	var TouchUi := preload("res://scripts/touch_ui.gd")
	var touch_layer := CanvasLayer.new()
	touch_layer.set_script(TouchUi)
	add_child(touch_layer)

func _ground_y(p: Vector3, fallback: float) -> float:
	var space := get_world_3d().direct_space_state
	if space == null:
		return fallback
	var q := PhysicsRayQueryParameters3D.create(Vector3(p.x, 60.0, p.z), Vector3(p.x, -20.0, p.z))
	var hit: Dictionary = space.intersect_ray(q)
	return hit.position.y if hit else fallback

func _spawn_enemies() -> void:
	var spots := enemy_spots()
	for i in spots.size():
		_spawn_knight(spots[i], SPECIES_SPOTS[i % SPECIES_SPOTS.size()])
	for i in WILD_SPOTS.size():
		if open_world == null:
			break
		var p: Vector3 = WILD_SPOTS[i]
		# height_at() is a coarse heightfield: on a slope it can sit a metre
		# under the real floor and the body spawns inside the hill and sinks.
		# Drop a ray on the actual collision surface and stand on that.
		p.y = _ground_y(p, open_world.height_at(p.x, p.z) + 0.2) + 0.25
		# the last two wild spawns are field bosses, the rest are normal game
		_spawn_knight(p, WILD_SPECIES[i % WILD_SPECIES.size()], i >= WILD_SPOTS.size() - 2)
	_spawn_biomes()

## The training maze (skeletons, lich at the far end), the forest herd and the
## town guard. Built once, deterministic, nothing per frame.
func _spawn_biomes() -> void:
	var maze_info: Dictionary = BiomeBuild.build_maze(self, 76.0, -32.0, 8, 8.0, 4.4, 14.0)
	var maze_spots: Array = maze_info.get("spots", [])
	for i in mini(10, maze_spots.size()):
		var p: Vector3 = maze_spots[i * 5 % maze_spots.size()]
		_spawn_knight(Vector3(p.x, 0.0, p.z), "skeleton" if i % 3 == 0 else "minion", i % 5 == 0)
	var lich_pos: Vector3 = maze_info.get("lich", Vector3(120, 0, 0))
	self.lich_pos = lich_pos
	var last_lich := _spawn_knight(lich_pos, "lich", true)
	if last_lich != null:
		last_lich.set_meta("lich", true)
	var secret_info: Dictionary = maze_info.get("secret", {})
	_spawn_secret(secret_info)
	if not secret_info.is_empty():
		secret_room = secret_info.get("room", Vector3.ZERO)
	_spawn_ring_relics()

	# forest: the widest species mix, one of each of the wild set
	var forest := [Vector3(160, 0, -34), Vector3(172, 0, 26), Vector3(186, 0, -12),
		Vector3(198, 0, 34), Vector3(208, 0, -40), Vector3(218, 0, 8),
		Vector3(228, 0, -22), Vector3(238, 0, 30)]
	var forest_kinds := ["wolf", "boar", "bear", "tiger", "spider", "croc", "fox", "auroch"]
	for i in forest.size():
		var p: Vector3 = forest[i]
		if open_world != null:
			p.y = open_world.height_at(p.x, p.z) + 0.2
		_spawn_knight(p, forest_kinds[i % forest_kinds.size()])

	var town_info: Dictionary = BiomeBuild.build_city(self, 300.0, 0.0, 84.0)
	for i in 4:
		var a := TAU * float(i) / 4.0
		_spawn_knight(Vector3(300.0 + cos(a) * 22.0, 0.0, sin(a) * 22.0), "skeleton")
	_spawn_knight(Vector3(300.0, 0.0, -46.0), "lich", true)

func _spawn_knight(pos: Vector3, kind := "", elite := false) -> Node3D:
	var e: Node3D = enemy_pool.acquire()
	if e == null:
		return null
	if e.has_method("set_elite"):
		e.call("set_elite", elite)
	if kind != "":
		e.set_species(kind)
	pos += Vector3(0, 0.5, 0)
	e.set("home", pos)
	e.set_meta("home", pos)
	e.global_position = pos
	e.call("on_pool_acquire")
	if not e.has_meta("wired"):
		e.set_meta("wired", true)
		e.defeated.connect(_on_enemy_defeated)
	return e

func _on_enemy_defeated() -> void:
	if quests != null:
		quests.on_enemy_killed()

## The maze's lie: an illusory wall in the east wall with a sealed alcove and
## one cache behind it. The wall falls after three blows; the cache pays the
## run's only Estus shard. Both states survive the save.
func _spawn_secret(info: Dictionary) -> void:
	if info.is_empty():
		return
	var door: Vector3 = info.get("door", Vector3.ZERO)
	var room: Vector3 = info.get("room", Vector3.ZERO)
	if not secret_open:
		var wall: Node3D = load("res://scripts/illusory_wall.gd").new()
		wall.name = "IllusoryWall"
		add_child(wall)
		wall.global_position = door
		wall.call("setup", float(info.get("open", 5.0)), float(info.get("height", 3.5)), 0.62)
		wall.connect("broken", _on_secret_broken)
		wall.connect("whisper", _on_secret_whisper)
		secret_wall = wall
	if secret_taken:
		return
	secret_cache = Area3D.new()
	secret_cache.name = "SecretCache"
	secret_cache.collision_layer = 0
	secret_cache.collision_mask = Layers.PLAYER
	secret_cache.monitoring = true
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(4.4, 3.0, 4.4)
	shape.shape = box
	shape.position.y = 1.5
	secret_cache.add_child(shape)
	add_child(secret_cache)
	secret_cache.global_position = Vector3(room.x, 0.0, room.z)
	secret_cache.body_entered.connect(func(body: Node) -> void:
		if body != null and body.is_in_group("player"):
			_take_secret()
	)

func _on_secret_whisper() -> void:
	_toast_line("هذا الحجر لا يردّ صدى — جرّب الضربة")

func _on_secret_broken() -> void:
	if secret_open:
		return
	secret_open = true
	_toast_line("الجدار الوهمي انهار — ممرّ مخفيّ")
	save_run()

## The cache: souls, forge shards and the run's single permanent Estus charge.
func _take_secret() -> void:
	if secret_taken:
		return
	secret_taken = true
	if secret_cache != null and is_instance_valid(secret_cache):
		secret_cache.queue_free()
		secret_cache = null
	add_souls(900)
	shards += 3
	estus_shards += 1
	if player != null:
		player.set("estus_max", flask_cap())
		player.set("estus", flask_cap())
	refresh_shards()
	_toast_line("كنز مخفيّ — 900 روح · شظية أستوس (+1) · 3 شظايا عظام")
	save_run()


func _check_city_entry() -> void:
	if quests == null or player == null or city_entered:
		return
	if player.global_position.x > 252.0:
		city_entered = true
		quests.on_city()

## Three reused chunks per corpse. They rest, freeze after two seconds and go
## back to the pool, so a hall full of dead knights adds no physics work.
func spawn_debris(at: Vector3, count: int = 3) -> void:
	if debris_pool == null:
		return
	for i in count:
		var chunk = debris_pool.acquire()
		if chunk == null:
			return
		chunk.global_position = at + Vector3(randf_range(-0.25, 0.25), 0.45, randf_range(-0.25, 0.25))
		var out := Vector3(randf_range(-1.4, 1.4), randf_range(1.6, 2.6), randf_range(-1.4, 1.4))
		var spin := Vector3(randf_range(-6, 6), randf_range(-6, 6), randf_range(-6, 6))
		chunk.launch(out, spin)

## The golden swallow: a small warm ring and a few motes at the player's chest
## when the estus gulp lands.
func spawn_heal_fx(at: Vector3) -> void:
	if fx == null:
		return
	var chest := at + Vector3(0, 1.1, 0)
	fx.cast(chest, Color(1.0, 0.66, 0.22), false)
	fx.sparks(chest, Color(1.0, 0.78, 0.32), 7)

## Sorcery aimed at the player: a soul bolt from the lich's hand. It is a slow,
## fat, self-lit pink-violet sphere so it reads against the dark maze and can be
## rolled through, and it dies on the first thing it touches.
func enemy_bolt(from: Vector3, aim: Vector3, dmg: float, speed: float, src: Node3D) -> void:
	if proj_pool == null:
		return
	var proj: Node3D = proj_pool.acquire()
	if proj == null:
		return
	proj.pool = proj_pool
	proj.setup(dmg, speed, Color(0.72, 0.44, 1.0), "player", "bolt")
	proj.pierce = 0
	proj.on_hit = Callable()
	var dir := (aim - from).normalized()
	proj.dir = dir
	proj.shooter = src
	proj.global_position = from + dir * 0.7

## A parried blow: a hot white ring where the blade caught the steel and a
## fan of sparks, with no light and no particles of its own.
func spawn_parry_fx(at: Vector3) -> void:
	if fx == null:
		return
	fx.cast(at, Color(0.98, 0.94, 0.82), false)
	fx.sparks(at, Color(1.0, 0.88, 0.55), 11)

## The treasure chest from the map stands here; walking into it opens it once
## and pays souls (quest step 3 of the opening chain).
func _spawn_treasure() -> void:
	var area := Area3D.new()
	area.name = "Treasure"
	area.collision_layer = 0
	area.collision_mask = Layers.PLAYER
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.8, 1.6, 1.8)
	shape.shape = box
	area.add_child(shape)
	area.position = world_info.get("treasure", Vector3.ZERO) + Vector3(0, 0.8, 0)
	area.set_meta("opened", false)
	area.body_entered.connect(func(body: Node3D) -> void:
		if area.get_meta("opened") or not body.is_in_group("player"):
			return
		area.set_meta("opened", true)
		_grant_treasure(LootScript.roll(loot_rng))
		if quests != null:
			quests.on_treasure())
	add_child(area)

## A chest out in the desert by the second fire that is not a chest: it breathes,
## wakes when you come close and bites. One kill, one big payout, never returns.
func _spawn_mimic() -> void:
	if mimic_dead:
		return
	mimic = CharacterBody3D.new()
	mimic.name = "Mimic"
	mimic.set_script(MimicScript)
	mimic.position = Vector3(66.0, open_world.height_at(66.0, 20.0) if open_world != null else 0.0, 20.0)
	mimic.position.y = _ground_y(mimic.position, mimic.position.y + 0.2) + 0.05
	mimic.rotation.y = -2.1
	add_child(mimic)

## Applies one rolled chest reward. Kept separate from the area callback so the
## headless check can award every row of the table without walking the map.
func _grant_treasure(reward: Dictionary) -> void:
	add_souls(int(reward.get("souls", 0)))
	if player != null:
		var estus := int(reward.get("estus", 0))
		if estus > 0:
			player.estus = mini(player.estus + estus, maxi(MAX_ESTUS, flask_cap()))
		if int(reward.get("upgrade", 0)) > 0:
			upgrades += 1
			player.bonus_hp = 10.0 * upgrades
			player.refresh_stats()
			player.hp = minf(player.hp + 10.0, player.max_hp)
		var resin := int(reward.get("resin", 0))
		if resin > 0:
			player.resin = mini(int(player.resin) + resin, MAX_RESIN)
	_toast_line(LootScript.describe(reward))

## Re-fills every spot whose knight is gone (dead knights leave the
## "enemies" group, so their spot frees up for the bonfire or a death
## respawn to call this).
func _respawn_enemies() -> void:
	var spots := enemy_spots()
	for i in spots.size():
		var pos: Vector3 = spots[i]
		var occupied := false
		for e in get_tree().get_nodes_in_group("enemies"):
			if is_instance_valid(e) and e.has_meta("home"):
				var h: Vector3 = e.get_meta("home")
				if Vector2(h.x - pos.x, h.z - pos.z).length() < 0.5:
					occupied = true
					break
		if not occupied:
			_spawn_knight(pos, SPECIES_SPOTS[i % SPECIES_SPOTS.size()])

func _spawn_boss() -> void:
	boss = CharacterBody3D.new()
	boss.set_script(BossScript)
	boss.position = world_info.get("boss", Vector3(0, 1, 34)) + Vector3(0, 1.0, 0)
	add_child(boss)
	boss.engaged.connect(_on_boss_engaged)
	boss.defeated.connect(report_victory)
	_spawn_fog_gate()

## The mist wall across the arena's south edge: crossing it seals the fight in,
## and only the boss's death dissolves it. A new boss spawns a fresh gate.
func _spawn_fog_gate() -> void:
	for old in get_tree().get_nodes_in_group("fog_gate"):
		old.queue_free()
	var gate := Node3D.new()
	gate.set_script(preload("res://scripts/fog_gate.gd"))
	var boss_pos: Vector3 = world_info.get("boss", Vector3(0, 1, 34))
	gate.position = Vector3(boss_pos.x, 0.0, boss_pos.z - 14.0)
	add_child(gate)
	gate.setup(60.0, boss)

func _on_boss_engaged() -> void:
	boss_bar_bg.visible = true
	boss_bar_title.visible = true
	if boss_intro != null:
		boss_intro.play(boss_bar_title.text)

# ---------------------------------------------------------------- UI

func _build_ui() -> void:
	var ui := CanvasLayer.new()
	ui.name = "UIStatic"
	ui.layer = 0
	add_child(ui)
	# Dynamic layer: only the bar fills live here, so the static frame, labels
	# and boss bar never join the redraw of a changing fill.
	var dyn := CanvasLayer.new()
	dyn.name = "UIDynamic"
	dyn.layer = 1
	add_child(dyn)
	hud_static = ui
	hud_dynamic = dyn

	hp_fill = _bar(ui, dyn, Vector2(24, 22), Vector2(340, 18), Color(0.62, 0.10, 0.10))
	st_fill = _bar(ui, dyn, Vector2(24, 46), Vector2(260, 12), Color(0.35, 0.52, 0.18))
	mp_fill = _bar(ui, dyn, Vector2(24, 64), Vector2(200, 12), Color(0.22, 0.34, 0.62))
	# Bleed bar: a thin crimson line tucked between health and stamina, hidden
	# until the first cut lands. Souls shows status buildup right under health.
	bleed_bg = ColorRect.new()
	bleed_bg.color = Color(0.10, 0.02, 0.02, 0.75)
	bleed_bg.position = Vector2(24, 41)
	bleed_bg.size = Vector2(340, 4)
	bleed_bg.visible = false
	bleed_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(bleed_bg)
	bleed_fill = ColorRect.new()
	bleed_fill.color = Color(0.66, 0.06, 0.06)
	bleed_fill.position = Vector2(25, 42)
	bleed_fill.size = Vector2(0, 2)
	bleed_fill.visible = false
	bleed_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dyn.add_child(bleed_fill)
	focus_tag = Label.new()
	focus_tag.text = "FOCUS"
	focus_tag.position = Vector2(232, 58)
	focus_tag.add_theme_font_size_override("font_size", 14)
	focus_tag.add_theme_color_override("font_color", Color(0.55, 0.65, 0.95))
	dyn.add_child(focus_tag)

	hp_text = Label.new()
	hp_text.position = Vector2(376, 19)
	hp_text.add_theme_font_size_override("font_size", 18)
	ui.add_child(hp_text)

	estus_label = Label.new()
	estus_label.position = Vector2(24, 84)
	estus_label.text = "ESTUS  ×3"
	estus_label.add_theme_font_size_override("font_size", 18)
	estus_label.add_theme_color_override("font_color", Color(0.95, 0.7, 0.3))
	ui.add_child(estus_label)

	# Resin pouch: quiet when empty, ember-orange with seconds while lit.
	resin_label = Label.new()
	resin_label.position = Vector2(24, 136)
	resin_label.text = ""
	resin_label.add_theme_font_size_override("font_size", 16)
	resin_label.add_theme_color_override("font_color", Color(1.0, 0.52, 0.2, 0.92))
	ui.add_child(resin_label)

	souls_label = Label.new()
	souls_label.position = Vector2(24, 110)
	souls_label.text = "SOULS  0"
	souls_label.add_theme_font_size_override("font_size", 18)
	souls_label.add_theme_color_override("font_color", Color(0.9, 0.85, 0.7))
	ui.add_child(souls_label)

	# Shards line under the souls: the forge currency, hidden at zero so an
	# untouched run stays clean.
	shards_label = Label.new()
	shards_label.position = Vector2(24, 134)
	shards_label.text = "SHARDS  0"
	shards_label.add_theme_font_size_override("font_size", 16)
	shards_label.add_theme_color_override("font_color", Color(0.78, 0.76, 0.7))
	shards_label.visible = false
	ui.add_child(shards_label)

	# Forge line: sits above the kindle line so both offers read at the fire.
	forge_prompt = Label.new()
	forge_prompt.anchor_left = 0.5
	forge_prompt.anchor_right = 0.5
	forge_prompt.anchor_top = 1.0
	forge_prompt.anchor_bottom = 1.0
	forge_prompt.offset_left = -380
	forge_prompt.offset_right = 380
	forge_prompt.offset_top = -134
	forge_prompt.offset_bottom = -108
	forge_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	forge_prompt.add_theme_font_size_override("font_size", 19)
	forge_prompt.add_theme_color_override("font_color", Color(0.92, 0.8, 0.55))
	forge_prompt.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	forge_prompt.add_theme_constant_override("shadow_offset_y", 2)
	forge_prompt.visible = false
	ui.add_child(forge_prompt)

	# Bonfire line: the one place the game tells you souls can buy a flask charge.
	kindle_prompt = Label.new()
	kindle_prompt.anchor_left = 0.5
	kindle_prompt.anchor_right = 0.5
	kindle_prompt.anchor_top = 1.0
	kindle_prompt.anchor_bottom = 1.0
	kindle_prompt.offset_left = -380
	kindle_prompt.offset_right = 380
	kindle_prompt.offset_top = -104
	kindle_prompt.offset_bottom = -74
	kindle_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	kindle_prompt.add_theme_font_size_override("font_size", 20)
	kindle_prompt.add_theme_color_override("font_color", Color(1.0, 0.72, 0.3))
	kindle_prompt.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	kindle_prompt.add_theme_constant_override("shadow_offset_y", 2)
	kindle_prompt.visible = false
	ui.add_child(kindle_prompt)

	# Hollow line: the curse's price, shown only at a fire while it still holds.
	hollow_prompt = Label.new()
	hollow_prompt.anchor_left = 0.5
	hollow_prompt.anchor_right = 0.5
	hollow_prompt.anchor_top = 1.0
	hollow_prompt.anchor_bottom = 1.0
	hollow_prompt.offset_left = -380
	hollow_prompt.offset_right = 380
	hollow_prompt.offset_top = -138
	hollow_prompt.offset_bottom = -112
	hollow_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hollow_prompt.add_theme_font_size_override("font_size", 19)
	hollow_prompt.add_theme_color_override("font_color", Color(0.78, 0.88, 1.0))
	hollow_prompt.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	hollow_prompt.add_theme_constant_override("shadow_offset_y", 2)
	hollow_prompt.visible = false
	ui.add_child(hollow_prompt)

	# Warp line: sits above the forge line; only shows at a fire.
	warp_prompt = Label.new()
	warp_prompt.anchor_left = 0.5
	warp_prompt.anchor_right = 0.5
	warp_prompt.anchor_top = 1.0
	warp_prompt.anchor_bottom = 1.0
	warp_prompt.offset_left = -380
	warp_prompt.offset_right = 380
	warp_prompt.offset_top = -168
	warp_prompt.offset_bottom = -142
	warp_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	warp_prompt.add_theme_font_size_override("font_size", 19)
	warp_prompt.add_theme_color_override("font_color", Color(1.0, 0.72, 0.3))
	warp_prompt.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	warp_prompt.add_theme_constant_override("shadow_offset_y", 2)
	warp_prompt.visible = false
	ui.add_child(warp_prompt)

	weapon_label = Label.new()
	# top-right, under the pause button: the centred hint toast owns the middle row
	weapon_label.anchor_left = 1.0
	weapon_label.anchor_right = 1.0
	weapon_label.offset_left = -280
	weapon_label.offset_right = -24
	weapon_label.offset_top = 104
	weapon_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	weapon_label.text = "SWORD · PISTOL · SORCERY"
	weapon_label.add_theme_font_size_override("font_size", 18)
	weapon_label.add_theme_color_override("font_color", Color(0.75, 0.72, 0.65))
	ui.add_child(weapon_label)

	# Frame counter, top-right: the number that tells whether a switch helped.
	fps_label = Label.new()
	fps_label.anchor_left = 1.0
	fps_label.anchor_right = 1.0
	fps_label.offset_left = -150
	fps_label.offset_top = 130
	fps_label.offset_right = -20
	fps_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	fps_label.add_theme_font_size_override("font_size", 18)
	fps_label.add_theme_color_override("font_color", Color(0.85, 0.9, 0.75))
	ui.add_child(fps_label)

	boss_bar_bg = ColorRect.new()
	boss_bar_bg.name = "BossBarBg"
	boss_bar_bg.color = Color(0, 0, 0, 0.62)
	boss_bar_bg.anchor_left = 0.22
	boss_bar_bg.anchor_right = 0.78
	boss_bar_bg.anchor_top = 1.0
	boss_bar_bg.anchor_bottom = 1.0
	boss_bar_bg.offset_top = -110
	boss_bar_bg.offset_bottom = -92
	boss_bar_bg.visible = false
	ui.add_child(boss_bar_bg)
	boss_bar_fill = ColorRect.new()
	boss_bar_fill.color = Color(0.7, 0.15, 0.1)
	boss_bar_fill.set_anchors_preset(Control.PRESET_FULL_RECT)
	boss_bar_fill.offset_left = 2
	boss_bar_fill.offset_top = 2
	boss_bar_fill.offset_right = -2
	boss_bar_fill.offset_bottom = -2
	boss_bar_bg.add_child(boss_bar_fill)
	boss_bar_title = Label.new()
	boss_bar_title.text = "VHARAK, THE ASHEN WYRM"
	boss_bar_title.anchor_left = 0.22
	boss_bar_title.anchor_right = 0.78
	boss_bar_title.anchor_top = 1.0
	boss_bar_title.anchor_bottom = 1.0
	boss_bar_title.offset_top = -134
	boss_bar_title.offset_bottom = -112
	boss_bar_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	boss_bar_title.add_theme_font_size_override("font_size", 15)
	boss_bar_title.add_theme_color_override("font_color", Color(0.95, 0.86, 0.72))
	boss_bar_title.visible = false
	ui.add_child(boss_bar_title)
	# Souls boss card: letterbox + name reveal on engage, then it hands the
	# screen back to the HP bar. Input passes straight through it.
	boss_intro = Control.new()
	boss_intro.set_script(preload("res://scripts/boss_intro.gd"))
	ui.add_child(boss_intro)

	# Target bar: sits just under the stamina strip and follows whatever enemy
	# was hit last or is locked on, so "how much is left" is always readable.
	target_bar_bg = ColorRect.new()
	target_bar_bg.color = Color(0, 0, 0, 0.6)
	target_bar_bg.anchor_left = 0.28
	target_bar_bg.anchor_right = 0.72
	target_bar_bg.anchor_top = 1.0
	target_bar_bg.anchor_bottom = 1.0
	target_bar_bg.offset_top = -74
	target_bar_bg.offset_bottom = -60
	target_bar_bg.visible = false
	ui.add_child(target_bar_bg)
	target_bar_fill = ColorRect.new()
	target_bar_fill.color = Color(0.78, 0.22, 0.16)
	target_bar_fill.set_anchors_preset(Control.PRESET_FULL_RECT)
	target_bar_fill.offset_left = 2
	target_bar_fill.offset_top = 2
	target_bar_fill.offset_right = -2
	target_bar_fill.offset_bottom = -2
	target_bar_bg.add_child(target_bar_fill)
	target_label = Label.new()
	target_label.anchor_left = 0.28
	target_label.anchor_right = 0.72
	target_label.anchor_top = 1.0
	target_label.anchor_bottom = 1.0
	target_label.offset_top = -96
	target_label.offset_bottom = -76
	target_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	target_label.add_theme_font_size_override("font_size", 16)
	target_label.add_theme_color_override("font_color", Color(0.92, 0.86, 0.8))
	target_label.visible = false
	ui.add_child(target_label)
	lock_reticle = ReticleScript.new()
	ui.add_child(lock_reticle)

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

	_build_pause_menu()
	_build_start_menu()

	# opening quest chain, drawn on the HUD under the stats
	quests = Node.new()
	quests.name = "Quests"
	quests.set_script(QuestScript)
	add_child(quests)
	quests.setup(ui, ui_font)
	_untouch(ui)
	_untouch(dyn)

## Touch target off: labels, frames and decorative rects never intercept a tap,
## so a swipe that starts over the HUD still reaches the camera.
func _untouch(node: Node) -> void:
	for child in node.get_children():
		if child is Button:
			continue
		if child is Control:
			(child as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
		_untouch(child)

## In-game menu: a small button that pauses and offers resume / restart, so a
## phone player is never stuck with no way out of a fight or a death.
func _build_pause_menu() -> void:
	ui_font = load("res://assets/fonts/NotoSansArabic.ttf")
	var layer := CanvasLayer.new()
	layer.layer = 20
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(layer)

	var open := _menu_button("II", Color(0.25, 0.25, 0.3, 0.75), func() -> void: _set_paused(true))
	open.anchor_left = 1.0
	open.anchor_right = 1.0
	open.anchor_top = 0.0
	open.anchor_bottom = 0.0
	open.offset_left = -84
	open.offset_top = 18
	open.offset_right = -18
	open.offset_bottom = 84
	layer.add_child(open)

	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.02, 0.04, 0.82)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.visible = false
	layer.add_child(dim)
	pause_panel = dim

	var scroll := ScrollContainer.new()
	scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	scroll.offset_left = 14
	scroll.offset_top = 10
	scroll.offset_right = -14
	scroll.offset_bottom = -10
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	dim.add_child(scroll)

	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 10)
	scroll.add_child(box)
	pause_box = box

	var title := Label.new()
	title.text = "إيقاف مؤقت"
	title.set_meta("title", true)
	title.add_theme_font_override("font", ui_font)
	title.add_theme_font_size_override("font_size", 44)
	title.add_theme_color_override("font_color", Color(0.95, 0.88, 0.7))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)

	var hint := Label.new()
	hint.text = "العصا: حركة · سحب الشاشة: كاميرا · ATK: هجوم بالسلاح\nHVY: ضربة ثقيلة · ROLL: تدحرج · LOCK: تثبيت · EST: علاج"
	hint.add_theme_font_override("font", ui_font)
	hint.add_theme_font_size_override("font_size", 16)
	hint.add_theme_color_override("font_color", Color(0.8, 0.8, 0.85))
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(hint)

	var resume := _menu_button("استئناف", Color(0.28, 0.42, 0.3, 0.9), func() -> void: _set_paused(false))
	resume.set_meta("resume", true)
	box.add_child(resume)

	# Victory closes the win screen without a scene reload, so the cleared boss
	# and the souls stay. Only shown from the win banner.
	var cont := _menu_button("أكمل الاستكشاف", Color(0.3, 0.42, 0.32, 0.9), func() -> void:
		# The win lives in boss_defeated; clearing game_over lets a later death
		# still drop a bloodstain and open the death screen.
		game_over = false
		overlay.visible = false
		_set_paused(false))
	cont.set_meta("victory", true)
	cont.visible = false
	box.add_child(cont)

	var restart := _menu_button("إعادة اللعب", Color(0.5, 0.22, 0.18, 0.9), func() -> void:
		get_tree().paused = false
		get_tree().reload_current_scene())
	restart.set_meta("restart", true)
	box.add_child(restart)

	# Back to the title screen: PLAY there resumes this same run.
	box.add_child(_menu_button("القائمة الرئيسية", Color(0.26, 0.26, 0.34, 0.9),
		_open_start_menu))

	# Graphics + battery settings (tiers change real settings, not just scale).
	quality_btn = _menu_button("", Color(0.22, 0.26, 0.34, 0.9), func() -> void:
		Quality.cycle_tier())
	box.add_child(quality_btn)
	fps_btn = _menu_button("", Color(0.22, 0.26, 0.34, 0.9), func() -> void:
		Quality.cycle_fps_lock())
	box.add_child(fps_btn)

	volume_btn = _menu_button("", Color(0.22, 0.26, 0.34, 0.9), func() -> void:
		_cycle_volume())
	box.add_child(volume_btn)
	var save_b := _menu_button("حفظ اللعبة الآن", Color(0.26, 0.36, 0.28, 0.9), func() -> void:
		if save_run():
			_toast_line("تم الحفظ"))
	box.add_child(save_b)
	var load_b := _menu_button("تحميل آخر حفظ", Color(0.3, 0.3, 0.4, 0.9), func() -> void:
		if load_run():
			_toast_line("تم التحميل")
			_set_paused(false))
	box.add_child(load_b)
	upgrade_btn = _menu_button("تطوير القدرات", Color(0.34, 0.30, 0.16, 0.9), func() -> void:
		_buy_upgrade())
	box.add_child(upgrade_btn)

	skill_btn = _menu_button("شجرة المهارات", Color(0.32, 0.26, 0.14, 0.9), func() -> void:
		_open_skills())
	box.add_child(skill_btn)

	talisman_btn = _menu_button("التمائم", Color(0.30, 0.24, 0.30, 0.9), func() -> void:
		_open_talismans())
	box.add_child(talisman_btn)

	# Level-up panel on its own CanvasLayer so it sits above the menu and the
	# touch pad, and keeps input while the tree is paused.
	var stat_layer := CanvasLayer.new()
	stat_layer.name = "StatLayer"
	stat_layer.layer = 20
	add_child(stat_layer)
	stat_panel = StatPanelScript.new()
	stat_panel.process_mode = Node.PROCESS_MODE_ALWAYS
	stat_layer.add_child(stat_panel)
	stat_panel.setup(stats)
	stat_panel.confirmed.connect(_on_stats_confirmed)
	stat_panel.respec_requested.connect(_on_stats_respec)

	skill_panel = SkillPanelScript.new()
	skill_panel.process_mode = Node.PROCESS_MODE_ALWAYS
	stat_layer.add_child(skill_panel)
	skill_panel.setup(skills)
	skill_panel.purchase_requested.connect(_on_skill_buy)
	skill_panel.respec_requested.connect(_on_skill_respec)

	talisman_panel = TalismanPanelScript.new()
	talisman_panel.process_mode = Node.PROCESS_MODE_ALWAYS
	stat_layer.add_child(talisman_panel)
	talisman_panel.setup()
	talisman_panel.equip_requested.connect(_on_ring_equip)

	# Isolation switches: turn one heavy pass off at a time while the frame
	# counter top-right shows the result, so the phone tells us what costs.
	var iso_grid := GridContainer.new()
	iso_grid.columns = 2
	iso_grid.add_theme_constant_override("h_separation", 10)
	iso_grid.add_theme_constant_override("v_separation", 10)
	box.add_child(iso_grid)
	fog_btn = _menu_button("", Color(0.2, 0.22, 0.3, 0.9), func() -> void: _toggle_iso("fog"))
	glow_btn = _menu_button("", Color(0.2, 0.22, 0.3, 0.9), func() -> void: _toggle_iso("glow"))
	shadow_btn = _menu_button("", Color(0.2, 0.22, 0.3, 0.9), func() -> void: _toggle_iso("shadow"))
	enemy_btn = _menu_button("", Color(0.2, 0.22, 0.3, 0.9), func() -> void: _toggle_iso("enemy"))
	for b: Button in [fog_btn, glow_btn, shadow_btn, enemy_btn]:
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 20)
		iso_grid.add_child(b)

	Quality.tier_changed.connect(func(_t: int) -> void: _refresh_settings_buttons())
	Quality.fps_lock_changed.connect(func(_f: int) -> void: _refresh_settings_buttons())
	_refresh_settings_buttons()

## Title screen. Everything a player needs before the first enemy sits here:
## PLAY, continue from the last save, save, and every setting in one list. The
## tree is paused behind it, so the dungeon does not fight you while you read.
func _build_start_menu() -> void:
	var layer := CanvasLayer.new()
	layer.name = "StartLayer"
	layer.layer = 30
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(layer)

	var bg := ColorRect.new()
	bg.color = Color(0.02, 0.02, 0.03, 0.95)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(bg)
	start_panel = bg

	# Scrolls on a phone in landscape, and keeps the column from stretching to
	# the full width on a tablet: 620 px of content, centred.
	var side := maxf(18.0, (get_viewport().get_visible_rect().size.x - 620.0) * 0.5)
	var scroll := ScrollContainer.new()
	scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	scroll.offset_left = side
	scroll.offset_top = 6
	scroll.offset_right = -side
	scroll.offset_bottom = -6
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	bg.add_child(scroll)

	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 6)
	scroll.add_child(box)

	var title := Label.new()
	title.text = "AVALON  II"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_override("font", ui_font)
	title.add_theme_font_size_override("font_size", 34)
	title.add_theme_color_override("font_color", Color(0.93, 0.78, 0.42))
	box.add_child(title)

	var sub := Label.new()
	sub.text = "زنزانة الرمال · طريق التنين الرمادي"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_override("font", ui_font)
	sub.add_theme_font_size_override("font_size", 15)
	sub.add_theme_color_override("font_color", Color(0.68, 0.66, 0.62))
	box.add_child(sub)

	play_btn = _start_button(box, "PLAY — ابدأ اللعب", Color(0.46, 0.36, 0.12, 0.95), _start_run, 50, 26)
	start_load_btn = _start_button(box, "متابعة آخر حفظ", Color(0.20, 0.26, 0.34, 0.92),
		func() -> void:
			if load_run():
				_start_run()
				_toast_line("تم تحميل الحفظ")
			else:
				_toast_line("لا يوجد حفظ"),
		46, 21)
	start_save_btn = _start_button(box, "حفظ اللعبة", Color(0.20, 0.30, 0.22, 0.92),
		func() -> void:
			if save_run():
				_toast_line("تم حفظ اللعبة"),
		46, 21)

	var section := Label.new()
	section.text = "الإعدادات"
	section.add_theme_font_override("font", ui_font)
	section.add_theme_font_size_override("font_size", 17)
	section.add_theme_color_override("font_color", Color(0.62, 0.60, 0.56))
	box.add_child(section)

	# All seven settings on one two-column grid: four rows instead of seven,
	# so the whole screen fits a landscape phone without scrolling.
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 6)
	box.add_child(grid)
	s_quality_btn = _start_button(grid, "", Color(0.22, 0.26, 0.34, 0.9),
		func() -> void: Quality.cycle_tier(), 38, 18)
	s_fps_btn = _start_button(grid, "", Color(0.22, 0.26, 0.34, 0.9),
		func() -> void: Quality.cycle_fps_lock(), 38, 18)
	s_volume_btn = _start_button(grid, "", Color(0.22, 0.26, 0.34, 0.9), _cycle_volume, 38, 18)
	s_fog_btn = _start_button(grid, "", Color(0.20, 0.22, 0.30, 0.9),
		func() -> void: _toggle_iso("fog"), 38, 18)
	s_glow_btn = _start_button(grid, "", Color(0.20, 0.22, 0.30, 0.9),
		func() -> void: _toggle_iso("glow"), 38, 18)
	s_shadow_btn = _start_button(grid, "", Color(0.20, 0.22, 0.30, 0.9),
		func() -> void: _toggle_iso("shadow"), 38, 18)
	s_enemy_btn = _start_button(grid, "", Color(0.20, 0.22, 0.30, 0.9),
		func() -> void: _toggle_iso("enemy"), 38, 18)

	var hint := Label.new()
	hint.text = "اسحب الشاشة لتدوير الكاميرا · LOCK يثبّت العدو · ROLL مراوغة"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.add_theme_font_override("font", ui_font)
	hint.add_theme_font_size_override("font_size", 13)
	hint.add_theme_color_override("font_color", Color(0.55, 0.54, 0.50))
	box.add_child(hint)

	_refresh_start_buttons()
	_refresh_settings_buttons()

func _start_button(parent: Container, text: String, color: Color, action: Callable,
		height: int = 52, font_size: int = 24) -> Button:
	# Tighter padding than the pause menu: the title screen stacks nine rows.
	var b := _menu_button(text, color, action, 6, height)
	b.custom_minimum_size = Vector2(0, height)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.add_theme_font_size_override("font_size", font_size)
	parent.add_child(b)
	return b

## PLAY: the only way out of the title screen into the world.
func _start_run() -> void:
	started = true
	if start_panel != null:
		start_panel.visible = false
	if pause_panel != null:
		pause_panel.visible = false
	if overlay != null:
		overlay.visible = false
	get_tree().paused = false
	_refresh_start_buttons()

## Back to the title screen from the pause menu; the run keeps its state.
func _open_start_menu() -> void:
	if start_panel == null:
		return
	start_panel.visible = true
	if pause_panel != null:
		pause_panel.visible = false
	if overlay != null:
		overlay.visible = false
	game_over = false
	get_tree().paused = true
	_refresh_start_buttons()
	_refresh_settings_buttons()

func _refresh_start_buttons() -> void:
	if play_btn != null:
		play_btn.text = "PLAY — أكمل اللعب" if started else "PLAY — ابدأ اللعب"
	if start_save_btn != null:
		start_save_btn.visible = started
	if start_load_btn != null:
		start_load_btn.visible = SaveGame.has_save()

## Souls buy stat points now: the menu button opens the level-up sheet where the
## player sees every value before and after, then pays what they confirm.
func _buy_upgrade() -> void:
	if stat_panel == null or stats == null:
		return
	stat_panel.open(souls)

func _on_stats_confirmed(picks: Dictionary, cost: int) -> void:
	if cost > souls or player == null:
		return
	souls -= cost
	for k in picks:
		stats.levels[k] = int(stats.levels[k]) + int(picks[k])
	player.bonus_hp = 10.0 * upgrades
	player.refresh_stats()
	refresh_souls()
	stat_panel.souls = souls
	stat_panel._refresh()
	_toast_line("المستوى %d · صحة %d" % [stats.character_level(), int(player.max_hp)])
	save_run()

## Four rings resting in the world: the hidden alcove, the waste west of the
## maze, the forest floor and the city plaza. One pickup each, kept in the save.
func _spawn_ring_relics() -> void:
	var spots := {
		"iron": secret_room,
		"wolf": Vector3(46.0, 0.0, -34.0),
		"ember": Vector3(170.0, 0.0, -2.0),
		"serpent": Vector3(300.0, 0.0, 18.0),
	}
	for id in spots:
		if rings_found.has(id) or ring_relics.has(id):
			continue
		var pos: Vector3 = spots[id]
		if id == "iron" and pos == Vector3.ZERO:
			continue
		if open_world != null and id != "iron":
			pos.y = open_world.height_at(pos.x, pos.z)
		pos.y = _ground_y(pos, pos.y + 0.2)
		var relic: Area3D = RingRelicScript.new()
		relic.set("ring_id", id)
		relic.name = "RingRelic_" + id
		add_child(relic)
		relic.global_position = pos
		ring_relics[id] = relic

func collect_ring(id: String) -> void:
	if not Talismans.has(id) or rings_found.has(id):
		return
	rings_found.append(id)
	ring_relics.erase(id)
	if ring_equipped == "" and player != null:
		ring_equipped = id
		player.set("ring", id)
		_toast_line("وجدت %s — ارتديته (%s)" % [Talismans.name_of(id), Talismans.desc_of(id)])
	else:
		_toast_line("وجدت %s — افتح القائمة (II) ثم «التمائم» لتبديله" % Talismans.name_of(id))
	save_run()

func apply_rings(found: Array, eq: String) -> void:
	rings_found = []
	for id in found:
		if Talismans.has(str(id)):
			rings_found.append(str(id))
	ring_equipped = eq if rings_found.has(eq) else ""
	if player != null:
		player.set("ring", ring_equipped)
	for id in ring_relics.keys():
		if rings_found.has(id):
			var r = ring_relics[id]
			if r != null and is_instance_valid(r):
				r.queue_free()
			ring_relics.erase(id)

func _on_ring_equip(id: String) -> void:
	if not rings_found.has(id):
		return
	if ring_equipped == id:
		ring_equipped = ""
		_toast_line("خلعت الخاتم")
	else:
		ring_equipped = id
		_toast_line("ارتديت %s — %s" % [Talismans.name_of(id), Talismans.desc_of(id)])
	if player != null:
		player.set("ring", ring_equipped)
	if talisman_panel != null:
		talisman_panel.open(rings_found, ring_equipped)
	save_run()

func _open_talismans() -> void:
	if talisman_panel == null:
		return
	talisman_panel.open(rings_found, ring_equipped)

func _open_skills() -> void:
	if skill_panel == null or skills == null:
		return
	skill_panel.open(souls)

## Souls buy a node once. The panel disables the button, but the game checks
## again so a stale panel can never spend twice.
func _on_skill_buy(id: String) -> void:
	if skills == null or player == null:
		return
	var d: Dictionary = skills.buy(id, souls)
	if d.is_empty():
		_toast_line("لا يمكن فتح هذه المهارة الآن")
		return
	souls -= int(d["souls"])
	player.refresh_skills()
	refresh_souls()
	skill_panel.souls = souls
	skill_panel._refresh()
	_toast_line("مهارة جديدة: %s" % d["ar"])
	save_run()

func _on_skill_respec() -> void:
	if skills == null or skills.count() == 0:
		return
	var refund: int = skills.respec_refund()
	skills.respec()
	souls += refund
	player.refresh_skills()
	refresh_souls()
	skill_panel.souls = souls
	skill_panel._refresh()
	_toast_line("أُعيدت المهارات · +%d روح" % refund)
	save_run()

func _on_stats_respec() -> void:
	if player == null or stats == null:
		return
	var rc: int = stats.respec_cost()
	if stats.character_level() <= 1 or souls < rc:
		return
	souls -= rc
	stats.respec()
	player.bonus_hp = 10.0 * upgrades
	player.refresh_stats()
	refresh_souls()
	stat_panel.souls = souls
	stat_panel._refresh()
	_toast_line("أُعيد توزيع القدرات")
	save_run()


func _cycle_volume() -> void:
	var steps := [0.0, 0.35, 0.6, 0.8, 1.0]
	var i := 0
	if audio != null:
		for k in steps.size():
			if absf(float(steps[k]) - audio.volume) < 0.05:
				i = k
				break
	var next: float = steps[(i + 1) % steps.size()]
	if audio != null:
		audio.volume = next
	_refresh_settings_buttons()


## A full bleed bar tore open: the toast names it so the burst is never a
## mystery hit, and the HUD flash is already running from the damage.
func _on_bled(amount: float) -> void:
	_toast_line("نزيف — %d ضرر" % int(round(amount)))

func _toast_line(text: String) -> void:
	if quests != null and quests.get("toast") != null:
		var t: Label = quests.toast
		t.text = text
		t.visible = true
		quests._toast_t = 2.5


## One switch per suspect: fog, glow, shadows and the enemies themselves.
func _toggle_iso(key: String) -> void:
	match key:
		"fog":
			iso_fog = not iso_fog
			if world_env != null:
				world_env.fog_enabled = iso_fog
		"glow":
			iso_glow = not iso_glow
			if world_env != null:
				world_env.glow_enabled = iso_glow
		"shadow":
			iso_shadow = not iso_shadow
			if moon_light != null:
				moon_light.shadow_enabled = iso_shadow
		"enemy":
			iso_enemy = not iso_enemy
			_apply_enemy_iso()
	_refresh_settings_buttons()

func _apply_enemy_iso() -> void:
	for n in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(n):
			continue
		n.visible = iso_enemy
		n.process_mode = Node.PROCESS_MODE_INHERIT if iso_enemy else Node.PROCESS_MODE_DISABLED

func _refresh_settings_buttons() -> void:
	# One text per setting, assigned to both copies: the pause menu and the
	# title screen show the same value whichever one changed it.
	var q_text := "الجودة: %s" % Quality.TIER_NAMES[Quality.tier]
	var f_text := "الإطارات: %s" % ("تلقائي" if Quality.fps_lock == 0 else "%d FPS" % Quality.fps_lock)
	var v_text := "الصوت: %d%%" % int(round((audio.volume if audio != null else 0.8) * 100.0))
	var fog_text := "ضباب: %s" % ("مفعل" if iso_fog else "مغلق")
	var glow_text := "توهج: %s" % ("مفعل" if iso_glow else "مغلق")
	var shadow_text := "ظلال: %s" % ("مفعل" if iso_shadow else "مغلق")
	var enemy_text := "أعداء: %s" % ("مفعل" if iso_enemy else "مغلق")
	for b in [quality_btn, s_quality_btn]:
		if b != null:
			b.text = q_text
	for b in [fps_btn, s_fps_btn]:
		if b != null:
			b.text = f_text
	for b in [volume_btn, s_volume_btn]:
		if b != null:
			b.text = v_text
	for b in [fog_btn, s_fog_btn]:
		if b != null:
			b.text = fog_text
	for b in [glow_btn, s_glow_btn]:
		if b != null:
			b.text = glow_text
	for b in [shadow_btn, s_shadow_btn]:
		if b != null:
			b.text = shadow_text
	for b in [enemy_btn, s_enemy_btn]:
		if b != null:
			b.text = enemy_text
	if upgrade_btn != null:
		upgrade_btn.text = "ترقية +10 صحة — 200 روح" if souls >= 200 else "ترقية +10 صحة — تحتاج 200 روح (%d)" % souls

func _menu_button(text: String, color: Color, action: Callable, pad: int = 14,
		min_h: int = 54) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_override("font", ui_font)
	b.add_theme_font_size_override("font_size", 26)
	b.custom_minimum_size = Vector2(0, min_h)
	var sb := StyleBoxFlat.new()
	sb.bg_color = color
	sb.set_corner_radius_all(14)
	sb.set_content_margin_all(pad)
	b.add_theme_stylebox_override("normal", sb)
	b.add_theme_stylebox_override("hover", sb)
	b.add_theme_stylebox_override("pressed", sb)
	# phone taps: raw touch events never reach Button.pressed while mouse
	# emulation is off, so fire from gui_input as well.
	b.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventScreenTouch and ev.pressed:
			action.call())
	b.pressed.connect(func() -> void:
		if OS.get_name() != "Android":
			action.call())
	return b

func _set_paused(on: bool) -> void:
	get_tree().paused = on
	pause_panel.visible = on
	if on and not game_over:
		# A normal pause from gameplay: the win/death extras must not linger.
		for c in pause_box.get_children():
			if c.has_meta("victory"):
				c.visible = false
			elif c.has_meta("title"):
				c.text = "إيقاف مؤقت"

func _bar(ui: CanvasLayer, dyn: CanvasLayer, pos: Vector2, sz: Vector2, fill_color: Color) -> ColorRect:
	var bg := ColorRect.new()
	bg.color = Color(0, 0, 0, 0.55)
	bg.position = pos
	bg.size = sz
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(bg)
	var fill := ColorRect.new()
	fill.color = fill_color
	fill.position = pos + Vector2(2, 2)
	fill.size = sz - Vector2(4, 4)
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dyn.add_child(fill)
	return fill

var flash_t := 0.0
var _fps_timer := 0.0
var _hud_cache := {}
var _cull_timer := 0.0
var hud_static: CanvasLayer
var hud_dynamic: CanvasLayer

func _process(delta: float) -> void:
	_flush_hits()
	_check_city_entry()
	if warn_rect != null and player != null:
		var empty: bool = Time.get_ticks_msec() - int(player.blocked_at) < 450
		var a := 0.0
		if empty:
			a = 0.07 + 0.06 * (0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.008))
		warn_rect.color.a = a
	_update_dynamic_resolution(delta)
	_cull_timer += delta
	if _cull_timer >= 0.5:
		_cull_timer = 0.0
		var cam := get_viewport().get_camera_3d()
		if cam != null:
			Quality.cull_particles(cam.global_position)
	if player == null:
		return
	_update_hud(delta)
	_update_kindle_prompt()
	_update_forge_prompt()
	_check_far_fire(delta)
	_update_warp_prompt()
	_update_hollow_prompt()

## Event-driven HUD: a bar, a text or a colour is only written when its value
## actually moved, so an idle frame costs a handful of float compares and no
## Control redraw at all.
## Bottom bar for the enemy being fought: locked target first, otherwise the
## last one hit. Hidden the moment it dies, so the bar never lies.
func _update_target_bar() -> void:
	if target_bar_bg == null:
		return
	var t: Node3D = player.focus_target
	if player.get("locked_target") != null and is_instance_valid(player.get("locked_target")):
		t = player.get("locked_target")
	if t == null or not is_instance_valid(t) or not t.is_inside_tree() or float(t.get("hp")) <= 0.0:
		if lock_reticle != null and lock_reticle.target != null:
			lock_reticle.target = null
		if target_bar_bg.visible:
			target_bar_bg.visible = false
			target_label.visible = false
		return
	if lock_reticle != null:
		lock_reticle.target = t
	var ratio := clampf(float(t.get("hp")) / maxf(float(t.get("max_hp")), 1.0), 0.0, 1.0)
	if not target_bar_bg.visible:
		target_bar_bg.visible = true
		target_label.visible = true
	target_bar_fill.anchor_right = ratio
	# The boss carries no species/elite fields; reading them raw threw on every
	# frame the boss was the target, which killed the rest of this function.
	var raw_species = t.get("species")
	var shown: String = "BOSS" if t.is_in_group("boss") else str(raw_species).capitalize()
	if shown == "":
		shown = "ENEMY"
	var raw_elite = t.get("elite")
	if raw_elite != null and bool(raw_elite):
		shown = "ELITE " + shown
	target_label.text = "%s  %d / %d" % [shown, int(t.get("hp")), int(t.get("max_hp"))]

func _update_hud(delta: float) -> void:
	# Frame counter twice a second: reading it costs nothing, but the label is
	# rewritten only when the whole number changes.
	_fps_timer += delta
	if _fps_timer >= 0.5:
		_fps_timer = 0.0
		var fps_now := Engine.get_frames_per_second()
		if fps_now != int(_hud_cache.get("fps", -1)):
			_hud_cache["fps"] = fps_now
			fps_label.text = "%d FPS" % fps_now
	_update_target_bar()
	var hp_ratio: float = clampf(player.hp / player.max_hp, 0.0, 1.0)
	var st_ratio: float = clampf(player.stamina / player.max_stamina, 0.0, 1.0)
	var mp_ratio: float = clampf(player.mana / player.max_mana, 0.0, 1.0)
	if absf(hp_ratio - float(_hud_cache.get("hp", -1.0))) > 0.003:
		_hud_cache["hp"] = hp_ratio
		hp_fill.size.x = 336.0 * hp_ratio
	if absf(st_ratio - float(_hud_cache.get("st", -1.0))) > 0.003:
		_hud_cache["st"] = st_ratio
		st_fill.size.x = 256.0 * st_ratio
	if absf(mp_ratio - float(_hud_cache.get("mp", -1.0))) > 0.003:
		_hud_cache["mp"] = mp_ratio
		mp_fill.size.x = 196.0 * mp_ratio

	# Bleed: hidden at zero, and it pulses white-hot red once the bar is over
	# two thirds — the moment to break off and let the wound close.
	var bl_ratio: float = clampf(float(player.call("bleed_ratio")), 0.0, 1.0)
	var bl_on := bl_ratio > 0.001
	if bleed_bg.visible != bl_on:
		bleed_bg.visible = bl_on
		bleed_fill.visible = bl_on
		if bl_on:
			_hud_cache["bl"] = -1.0
	if bl_on and absf(bl_ratio - float(_hud_cache.get("bl", -1.0))) > 0.002:
		_hud_cache["bl"] = bl_ratio
		bleed_fill.size.x = 338.0 * bl_ratio
		bleed_fill.color = Color(1.0, 0.18, 0.12) if bl_ratio > 0.66 else Color(0.66, 0.06, 0.06)

	# Warning flash only runs while the warning is on: no sin() cost otherwise.
	var warn_st := st_ratio <= 0.01
	var warn_hp := hp_ratio < 0.3
	var warn_mp: bool = player.mana < player.CAST_FOCUS
	if not (warn_st or warn_hp or warn_mp):
		if bool(_hud_cache.get("warn", false)):
			_hud_cache["warn"] = false
			st_fill.color = Color(0.35, 0.52, 0.18)
			hp_fill.color = Color(0.62, 0.18, 0.14)
			mp_fill.color = Color(0.22, 0.34, 0.62)
	else:
		_hud_cache["warn"] = true
		flash_t += delta * 8.0
		var pulse := 0.5 + 0.5 * sin(flash_t)
		st_fill.color = Color(0.75, 0.15, 0.1).lerp(Color(0.35, 0.52, 0.18), pulse) if warn_st else Color(0.35, 0.52, 0.18)
		hp_fill.color = Color(0.8, 0.1, 0.08).lerp(Color(0.62, 0.18, 0.14), pulse) if warn_hp else Color(0.62, 0.18, 0.14)
		mp_fill.color = Color(0.22, 0.34, 0.62).lerp(Color(0.6, 0.6, 0.65), pulse) if warn_mp else Color(0.22, 0.34, 0.62)

	var hp_line := "%d / %d" % [maxi(ceili(player.hp), 0), int(player.max_hp)]
	if hp_line != str(_hud_cache.get("hp_line", "")):
		_hud_cache["hp_line"] = hp_line
		hp_text.text = hp_line
	var drinking: bool = player.get("state") == "drink"
	var estus_line := "ESTUS  ×%d" % player.estus
	if drinking:
		estus_line = ("ESTUS  ×%d  +" % player.estus) if bool(player.get("_drink_healed")) else ("ESTUS  ×%d  …" % player.estus)
	if estus_line != str(_hud_cache.get("estus", "")):
		_hud_cache["estus"] = estus_line
		estus_label.text = estus_line
	var estus_tint := Color(1.0, 0.82, 0.32) if drinking else Color(1, 1, 1)
	if estus_label.modulate != estus_tint:
		estus_label.modulate = estus_tint
	var weapon_line := "%s  ·  V: %s" % [player.WEAPON_NAMES[player.weapon], player.ART_NAMES[player.weapon]]
	if weapon_line != str(_hud_cache.get("wpn", "")):
		_hud_cache["wpn"] = weapon_line
		weapon_label.text = weapon_line
	var resin_line := ""
	if player.resin_lit():
		resin_line = "RESIN  %ds" % ceili(player.resin_left())
	elif int(player.resin) > 0:
		resin_line = "RESIN  ×%d" % int(player.resin)
	if resin_line != str(_hud_cache.get("resin", "")):
		_hud_cache["resin"] = resin_line
		resin_label.text = resin_line
	if boss != null:
		var b_ratio: float = clampf(boss.hp / boss.max_hp, 0.0, 1.0)
		if absf(b_ratio - float(_hud_cache.get("boss", -1.0))) > 0.003:
			_hud_cache["boss"] = b_ratio
			# anchor, not size: the fill is anchored to its parent, so a size
			# written here is thrown away by the next layout pass and the bar
			# never moved while the boss was being hit.
			boss_bar_fill.anchor_right = b_ratio
	if boss_defeated and boss_bar_bg.visible:
		boss_bar_bg.visible = false
		boss_bar_title.visible = false
