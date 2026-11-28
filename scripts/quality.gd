extends Node
## Graphics and battery budget: quality tiers that change real settings, an
## optional 30/60 FPS lock, a thermal guard that steps quality down before the
## phone throttles itself, and particle caps + off-screen culling.
##
## Autoloaded as `Quality` (project.godot [autoload]).

signal tier_changed(tier: int)
signal fps_lock_changed(fps: int)

enum Tier { LOW, MEDIUM, HIGH }

const TIER_NAMES := ["منخفض", "متوسط", "عالي"]
const TIER_PRESETS := [
	{"scale": 0.62, "shadow": 12.0, "far": 70.0, "msaa": Viewport.MSAA_DISABLED, "particles": 0.35, "fog": 0.0},
	{"scale": 0.80, "shadow": 20.0, "far": 110.0, "msaa": Viewport.MSAA_DISABLED, "particles": 0.7, "fog": 1.0},
	{"scale": 1.00, "shadow": 28.0, "far": 160.0, "msaa": Viewport.MSAA_2X, "particles": 1.0, "fog": 1.0},
]

const SAVE_PATH := "user://settings.cfg"

var tier: int = Tier.MEDIUM
var target_tier: int = Tier.HIGH
var fps_lock: int = 0 # 0 = engine default, else the locked rate
var particle_scale := 1.0
var auto_degrade := true
var fog_amount := 1.0

var _sun: DirectionalLight3D = null
var _camera: Camera3D = null
var _fog: Node = null
var _sample := 0.0
var _fps_acc := 0.0
var _fps_frames := 0
var _slow_seconds := 0.0
var _fast_seconds := 0.0
var _last_avg := 0.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	load_settings()

## The game hands its lights and camera over so a tier change moves real values.
func bind(sun: DirectionalLight3D, camera: Camera3D, fog: Node) -> void:
	_sun = sun
	_camera = camera
	_fog = fog
	_apply_values()

func set_tier(t: int, save := true) -> void:
	tier = clampi(t, Tier.LOW, Tier.HIGH)
	_apply_values()
	tier_changed.emit(tier)
	if save:
		save_settings()

func cycle_tier() -> void:
	set_tier((tier + 1) % (Tier.HIGH + 1))

func set_fps_lock(fps: int) -> void:
	fps_lock = maxi(fps, 0)
	Engine.max_fps = fps_lock
	fps_lock_changed.emit(fps_lock)
	save_settings()

func cycle_fps_lock() -> void:
	set_fps_lock(0 if fps_lock == 60 else (60 if fps_lock == 30 else 30))

func _apply_values() -> void:
	var p: Dictionary = TIER_PRESETS[tier]
	particle_scale = float(p["particles"])
	fog_amount = float(p["fog"])
	var vp := get_viewport()
	if vp != null:
		vp.scaling_3d_scale = float(p["scale"])
		vp.msaa_3d = int(p["msaa"])
	if _sun != null:
		_sun.directional_shadow_max_distance = float(p["shadow"])
	if _camera != null:
		_camera.far = float(p["far"])
	if _fog != null:
		_fog.visible = float(p["fog"]) > 0.0
	_reapply_particles()

## Thermal / frame-drop guard: three seconds under 34 fps steps one tier down.
## It only steps back up after eight calm seconds, so it never oscillates.
func _process(delta: float) -> void:
	_sample += delta
	_fps_acc += delta
	_fps_frames += 1
	if _sample < 1.0:
		return
	_sample = 0.0
	_last_avg = float(_fps_frames) / maxf(_fps_acc, 0.001)
	_fps_frames = 0
	_fps_acc = 0.0
	if not auto_degrade:
		return
	if _last_avg < 34.0:
		_slow_seconds += 1.0
		_fast_seconds = 0.0
	else:
		_slow_seconds = 0.0
		if _last_avg > 56.0:
			_fast_seconds += 1.0
	if _slow_seconds >= 3.0 and tier > Tier.LOW:
		_slow_seconds = 0.0
		set_tier(tier - 1)
	elif _fast_seconds >= 8.0 and tier < target_tier:
		_fast_seconds = 0.0
		set_tier(tier + 1)

func get_average_fps() -> float:
	return _last_avg

## Particle budget: clamp a burst to this tier's share of its full amount.
func cap_particles(p: CPUParticles3D, full_amount: int, continuous := false) -> void:
	if p == null:
		return
	p.amount = maxi(2, int(round(full_amount * particle_scale)))
	p.visibility_aabb = AABB(Vector3(-4, -4, -4), Vector3(8, 8, 8))
	p.set_meta("continuous", continuous)
	p.set_meta("full_amount", full_amount)
	p.add_to_group("fx_particles")

## A tier change re-budgets every live particle system, not only new bursts.
func _reapply_particles() -> void:
	if not is_inside_tree():
		return
	for n in get_tree().get_nodes_in_group("fx_particles"):
		if not is_instance_valid(n):
			continue
		var cp := n as CPUParticles3D
		if cp == null:
			continue
		var full := int(cp.get_meta("full_amount", cp.amount))
		cp.amount = maxi(2, int(round(full * particle_scale)))

## Off-camera culling, called at 2 Hz: bursts stop emitting, flames just hide.
func cull_particles(camera_at: Vector3) -> void:
	var nodes := get_tree().get_nodes_in_group("fx_particles")
	for n in nodes:
		if not is_instance_valid(n):
			continue
		var cp := n as CPUParticles3D
		if cp == null:
			continue
		var near := cp.global_position.distance_to(camera_at) <= 26.0
		if bool(cp.get_meta("continuous", false)):
			cp.visible = near
		elif not near and cp.emitting:
			cp.emitting = false

func save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("video", "tier", tier)
	cfg.set_value("video", "fps_lock", fps_lock)
	cfg.set_value("video", "auto_degrade", auto_degrade)
	cfg.save(SAVE_PATH)

func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return
	tier = int(cfg.get_value("video", "tier", tier))
	fps_lock = int(cfg.get_value("video", "fps_lock", fps_lock))
	auto_degrade = bool(cfg.get_value("video", "auto_degrade", auto_degrade))
	Engine.max_fps = fps_lock
	_apply_values()
