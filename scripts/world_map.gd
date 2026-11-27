extends Node3D
## KayKit Dungeon Remastered (CC0) map: rooms laid on a 4 m grid, walls
## generated from the floor set, props and collision. Big enough to walk.
##
## Pieces live in assets/kaykit/ (see assets/kaykit/ASSETS.md).

const CELL := 4.0
const K := "res://assets/kaykit/"
## Room rectangles in grid cells: x, z, width, depth.
const ROOMS := [
	Rect2i(4, 3, 16, 8),    # great arena (boss)
	Rect2i(10, 11, 2, 3),   # north corridor
	Rect2i(8, 14, 8, 8),    # entrance hall (bonfire, spawn)
	Rect2i(4, 16, 4, 2),    # west corridor
	Rect2i(0, 14, 4, 6),    # west chamber (training)
	Rect2i(16, 16, 4, 2),   # east corridor
	Rect2i(20, 14, 4, 6),   # east chamber (treasure)
]

var _cells := {}
var _origin := Vector3.ZERO
var _floors := {}   # piece name -> Array[Transform3D]
var _props := {}
var _walls: Array = []  # [Vector3 pos, float yaw]

func build() -> Dictionary:
	for r in ROOMS:
		for x in range(r.position.x, r.end.x):
			for z in range(r.position.y, r.end.y):
				_cells[Vector2i(x, z)] = true
	_origin = Vector3(12 * CELL, 0, 12 * CELL)
	_make_geometry()
	_flush()
	return {
		"spawn": cell_world(11, 20),
		"bonfire": cell_world(11, 19),
		"boss": cell_world(11, 6),
		"treasure": cell_world(22, 16),
		"training": cell_world(2, 17),
		"enemy_spots": [
			cell_world(6, 5), cell_world(9, 7), cell_world(14, 5),
			cell_world(17, 8), cell_world(12, 9), cell_world(1, 15),
			cell_world(2, 18), cell_world(22, 15), cell_world(22, 18),
		],
	}

func cell_world(cx: int, cz: int) -> Vector3:
	return Vector3(cx * CELL + CELL * 0.5, 0.0, cz * CELL + CELL * 0.5) - _origin

func _is_floor(cx: int, cz: int) -> bool:
	return _cells.has(Vector2i(cx, cz))

func _make_geometry() -> void:
	var to_floor := func(cx: int, cz: int) -> void:
		var p := cell_world(cx, cz)
		var roll := absi((cx * 73856093) ^ (cz * 19349663)) % 100
		var piece := "floor_tile_large"
		if roll < 8:
			piece = "floor_tile_large_rocks"
		elif roll < 12:
			piece = "floor_dirt_large"
		_add(_floors, piece, Transform3D(Basis(), p))

	for key in _cells.keys():
		var c: Vector2i = key
		to_floor.call(c.x, c.y)
		# walls grow where the floor stops, so rooms and corridors close up
		if not _is_floor(c.x, c.y - 1):
			_wall_at(cell_world(c.x, c.y) + Vector3(0, 0, -CELL * 0.5), 0.0)
		if not _is_floor(c.x, c.y + 1):
			_wall_at(cell_world(c.x, c.y) + Vector3(0, 0, CELL * 0.5), 0.0)
		if not _is_floor(c.x - 1, c.y):
			_wall_at(cell_world(c.x, c.y) + Vector3(-CELL * 0.5, 0, 0), PI * 0.5)
		if not _is_floor(c.x + 1, c.y):
			_wall_at(cell_world(c.x, c.y) + Vector3(CELL * 0.5, 0, 0), PI * 0.5)

	# --- props ---
	# arena pillars every four cells, so the fight has cover
	for cx in range(6, 18, 4):
		for cz in range(4, 10, 4):
			_add(_props, "pillar", Transform3D(Basis(), cell_world(cx, cz)))
			_add_box_collision(cell_world(cx, cz) + Vector3(0, 2, 0), Vector3(1.5, 4.0, 1.5))
	# torches on the arena north wall and the hall
	for cx in [5, 9, 13, 17]:
		_add(_props, "torch_lit", Transform3D(Basis().rotated(Vector3.UP, PI), cell_world(cx, 3) + Vector3(0, 1.2, -1.7)))
	_add(_props, "torch_lit", Transform3D(Basis(), cell_world(9, 20) + Vector3(0, 0.4, -1.7)))
	_add(_props, "torch_lit", Transform3D(Basis(), cell_world(13, 20) + Vector3(0, 0.4, -1.7)))
	# treasure room on the east
	_add(_props, "chest_gold", Transform3D(Basis().rotated(Vector3.UP, PI * 0.5), cell_world(22, 16)))
	_add_box_collision(cell_world(22, 16) + Vector3(0, 0.65, 0), Vector3(1.7, 1.3, 1.45), PI * 0.5)
	_add(_props, "barrel_large", Transform3D(Basis(), cell_world(21, 18)))
	_add(_props, "crates_stacked", Transform3D(Basis(), cell_world(22, 19)))
	_add(_props, "table_long", Transform3D(Basis().rotated(Vector3.UP, PI * 0.5), cell_world(21, 15)))
	_add(_props, "banner_red", Transform3D(Basis(), cell_world(20, 17) + Vector3(0, 0.6, 1.6)))
	# training chamber on the west
	_add(_props, "chest", Transform3D(Basis(), cell_world(1, 19)))
	_add(_props, "rubble_large", Transform3D(Basis(), cell_world(2, 18)))
	_add(_props, "keg", Transform3D(Basis(), cell_world(1, 16)))
	# dressing along the hall
	_add(_props, "banner_red", Transform3D(Basis(), cell_world(9, 15) + Vector3(0, 0.6, 1.6)))
	_add(_props, "banner_red", Transform3D(Basis(), cell_world(14, 15) + Vector3(0, 0.6, 1.6)))
	_add(_props, "chair", Transform3D(Basis(), cell_world(14, 20)))
	_add(_props, "barrel_large", Transform3D(Basis(), cell_world(8, 15)))

func _wall_at(pos: Vector3, yaw: float) -> void:
	_walls.append([pos, yaw])
	_add(_floors, "wall", Transform3D(Basis().rotated(Vector3.UP, yaw), pos))
	_add_box_collision(pos + Vector3(0, 2, 0), Vector3(4.0, 4.0, 0.8), yaw)

func _add(bucket: Dictionary, piece: String, xf: Transform3D) -> void:
	if not bucket.has(piece):
		bucket[piece] = []
	bucket[piece].append(xf)

## One MultiMeshInstance3D per piece type keeps the draw calls low on a phone.
func _flush() -> void:
	for piece in _floors:
		_spawn_multimesh(piece, _floors[piece])
	for piece in _props:
		_spawn_multimesh(piece, _props[piece])
	_build_ground()

func _spawn_multimesh(piece: String, xfs: Array) -> void:
	var scene: PackedScene = load(K + piece + ".glb")
	if scene == null:
		push_warning("missing map piece " + piece)
		return
	var node: Node3D = scene.instantiate()
	var src: MeshInstance3D = node.find_child("*", true, false) as MeshInstance3D
	if src == null:
		for m in node.find_children("*", "MeshInstance3D", true, false):
			src = m
			break
	if src == null:
		node.free()
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = src.mesh
	mm.instance_count = xfs.size()
	for i in xfs.size():
		mm.set_instance_transform(i, (xfs[i] as Transform3D) * src.transform)
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.name = piece
	add_child(mmi)
	node.free()

## One physics plane under everything: tiles are visual only, this is what the
## player actually stands on.
func _build_ground() -> void:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	var extent := Vector3(26 * CELL, 2.0, 24 * CELL)
	box.size = extent
	shape.shape = box
	body.add_child(shape)
	body.position = Vector3(12 * CELL, -1.0, 12 * CELL) - _origin
	add_child(body)

func _add_box_collision(pos: Vector3, size: Vector3, yaw := 0.0) -> void:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	body.position = pos
	body.rotation.y = yaw
	add_child(body)
