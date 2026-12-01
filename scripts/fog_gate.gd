extends Node3D
## Souls fog gate: a wall of pale mist across the south edge of the boss arena.
##
## It reads as a barrier you could push through, but the collision box holds you
## out until you commit; once the player crosses, it seals behind them and only
## the boss's death dissolves it. Mobile budget: one box collider, one
## unshaded translucent slab, a slow sine pulse — no lights, no particles.

const HEIGHT := 6.0
const THICKNESS := 1.2

var _body: StaticBody3D
var _mesh: MeshInstance3D
var _mat: StandardMaterial3D
var _boss: Node3D = null
var _dissolving := false
var _dissolve := 1.0
var _t := 0.0

func setup(p_width: float, boss: Node3D) -> void:
	position.y = 0.0
	_boss = boss
	add_to_group("fog_gate")
	_mat = StandardMaterial3D.new()
	_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat.albedo_color = Color(0.58, 0.63, 0.78, 0.5)
	_mat.emission_enabled = true
	_mat.emission = Color(0.35, 0.4, 0.55)
	_mat.emission_energy_multiplier = 0.25
	_mat.disable_receive_shadows = true
	var box := BoxMesh.new()
	box.size = Vector3(p_width, HEIGHT, THICKNESS)
	_mesh = MeshInstance3D.new()
	_mesh.mesh = box
	_mesh.material_override = _mat
	_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_mesh)
	var shape := BoxShape3D.new()
	shape.size = Vector3(p_width, HEIGHT, THICKNESS)
	_body = StaticBody3D.new()
	_body.collision_layer = 0  # passable until the player commits to the fight
	var col := CollisionShape3D.new()
	col.shape = shape
	_body.add_child(col)
	add_child(_body)

func _physics_process(delta: float) -> void:
	_t += delta
	# Pulse the mist so the wall never reads as dead geometry.
	var breathe := 0.5 + 0.05 * sin(_t * 1.7)
	if _dissolving:
		_dissolve = maxf(0.0, _dissolve - delta * 0.7)
		_mat.albedo_color.a = 0.5 * _dissolve * breathe
		if _dissolve <= 0.0:
			queue_free()
		return
	_mat.albedo_color.a = 0.5 * breathe
	# Boss gone (defeated or never spawned) lifts the gate.
	if _boss == null or not is_instance_valid(_boss) or _boss.get("state") == "dead":
		_dissolving = true
		_body.collision_layer = 0
		return
	# Once the player is inside, the gate seals behind them for the fight.
	var player := get_tree().get_first_node_in_group("player")
	if player != null and is_instance_valid(player):
		var inside: bool = player.global_position.z < global_position.z
		_body.collision_layer = 1 if inside else 0
		_mat.albedo_color.a = 0.72 * breathe if inside else 0.5 * breathe
