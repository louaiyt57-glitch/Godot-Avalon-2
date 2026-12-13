extends Node3D
## Souls illusory wall: a stretch of maze wall that is nothing but a lie.
##
## It looks like the stone around it, so nothing gives it away from across the
## hall; up close a violet seam breathes along the mortar and the stone answers
## the first blow with a hollow thud. Three sword blows and the lie falls: the
## collider dies, the panel sinks into rubble and the sealed alcove behind it
## opens for good. Budget: one box collider, one box mesh, one faint emission.

const HITS := 3

signal broken
signal whisper

var _body: StaticBody3D
var _mesh: MeshInstance3D
var _mat: StandardMaterial3D
var _hits := 0
var _open := false
var _t := 0.0
var _shake := 0.0
var _sink := 0.0
var _base_y := 0.0
var _whispered := false

func setup(width: float, height: float, depth: float) -> void:
	add_to_group("breakables")
	_mat = StandardMaterial3D.new()
	# The same stone as the maze (WALL_MAT in biome_build): the deception has to
	# hold at a glance, so it differs in nothing but the seam up close.
	_mat.albedo_color = Color(0.31, 0.27, 0.22)
	_mat.roughness = 0.95
	_mat.emission_enabled = true
	_mat.emission = Color(0.46, 0.30, 0.72)
	_mat.emission_energy_multiplier = 0.0
	var box := BoxMesh.new()
	box.size = Vector3(depth, height, width)
	_mesh = MeshInstance3D.new()
	_mesh.mesh = box
	_mesh.material_override = _mat
	_base_y = height * 0.5
	_mesh.position.y = _base_y
	add_child(_mesh)
	var shape := BoxShape3D.new()
	shape.size = Vector3(depth, height, width)
	_body = StaticBody3D.new()
	_body.collision_layer = 1
	_body.collision_mask = 0
	var col := CollisionShape3D.new()
	col.shape = shape
	col.position.y = height * 0.5
	_body.add_child(col)
	add_child(_body)

func is_open() -> bool:
	return _open

## Load path: the wall is already broken in the save, so it goes without any
## rubble, sound or toast.
func dissolve() -> void:
	_open = true
	_hits = HITS
	if _body != null:
		_body.collision_layer = 0
	if _mesh != null:
		_mesh.visible = false

## One sword blow. The first two only wake the seam and ring hollow; the third
## drops the wall.
func take_hit(_dmg: float, _from: Vector3) -> void:
	if _open:
		return
	_hits += 1
	_shake = 0.22
	var audio := get_tree().get_first_node_in_group("audio")
	if audio != null and audio.has_method("play"):
		audio.call("play", "hit", 0.62 if _hits < HITS else 0.4, 0.7)
	if _hits >= HITS:
		_break()
		return
	_mat.emission_energy_multiplier = 0.9 + 0.5 * float(_hits)

func _break() -> void:
	_open = true
	_body.collision_layer = 0
	var game := get_parent()
	if game != null:
		if game.has_method("spawn_debris"):
			game.call("spawn_debris", global_position + Vector3(0, 1.4, 0), 6)
		if game.has_method("spawn_parry_fx"):
			game.call("spawn_parry_fx", global_position + Vector3(0, 1.5, 0))
	broken.emit()

func _process(delta: float) -> void:
	_t += delta
	if _open:
		# The panel sinks and shrinks into the floor over a third of a second.
		_sink = minf(1.0, _sink + delta * 3.0)
		_mesh.position.y = _base_y - 1.2 * _sink
		_mesh.scale = Vector3(1.0, maxf(0.05, 1.0 - _sink), 1.0)
		_mat.emission_energy_multiplier = 1.4 * (1.0 - _sink)
		if _sink >= 1.0:
			_mesh.visible = false
		return
	# Close up, a violet seam breathes in the mortar: the only tell it gives.
	var player := get_tree().get_first_node_in_group("player")
	var near := 99.0
	if player != null and is_instance_valid(player):
		near = Vector2(player.global_position.x - global_position.x,
			player.global_position.z - global_position.z).length()
	var seam := 0.0
	if near < 6.5:
		seam = 0.30 * (0.6 + 0.4 * sin(_t * 2.3)) * (1.0 - near / 6.5)
	if _hits > 0:
		seam = maxf(seam, 0.9 + 0.5 * float(_hits) * (0.5 + 0.5 * sin(_t * 9.0)))
	_mat.emission_energy_multiplier = seam
	if near < 4.0 and not _whispered:
		_whispered = true
		whisper.emit()
	if _shake > 0.0:
		_shake = maxf(0.0, _shake - delta)
		var j := _shake * 0.09
		_mesh.position = Vector3(sin(_t * 71.0) * j, 0.0, cos(_t * 83.0) * j)
	else:
		_mesh.position = Vector3.ZERO
