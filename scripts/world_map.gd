extends Node3D
## KayKit Dungeon Remastered (CC0) map on a 4 m grid, split into room chunks.
##
## Rooms stream in when the player gets close and are handed to the deferred
## reaper when the player leaves, so geometry, MultiMeshes and colliders of far
## rooms are not resident during play.
##
## Pieces live in assets/kaykit/ (see assets/kaykit/ASSETS.md).

const CELL := 4.0
const K := "res://assets/kaykit/"
const LOAD_RADIUS := 18.0
const KEEP_RADIUS := 34.0
## Beyond DETAIL_RANGE a room draws one flat LOD box instead of its tiles.
const DETAIL_RANGE := 26.0
const COARSE_RANGE := 48.0

## Room rectangles in grid cells: x, z, width, depth.
const ROOMS := [
	Rect2i(4, 3, 16, 8),    # great arena (boss)
	Rect2i(10, 11, 2, 3),   # north corridor
	Rect2i(8, 14, 8, 8),    # entrance hall (bonfire, spawn)
	Rect2i(4, 16, 4, 2),    # west corridor
	Rect2i(0, 14, 4, 6),    # west chamber (training)
	Rect2i(16, 16, 4, 2),   # east corridor
	Rect2i(20, 14, 4, 6),   # east chamber (treasure)
	Rect2i(24, 15, 5, 2),   # exit tunnel into the open world
]

## East edge of these cells stays wall-free, so the tunnel actually opens.
const OPEN_EAST := [Vector2i(28, 15), Vector2i(28, 16)]

var _cells := {}
var _origin := Vector3.ZERO
var _room_of := {}            # Vector2i cell -> room index
var _room_rects: Array = []   # Rect2 in world x/z per room
var _data: Array = []         # per room: {floors:{}, props:{}, colliders:[]}
var _loaded := {}             # room index -> Node3D
var _pending: Array = []      # room indices waiting for their frame slot
var _reaper: Node = null
var _cache := {}              # piece -> Mesh (loaded once, shared)
var _mats := {}               # piece -> Material sharing one atlas
var _torch_lights: Array = [] # OmniLights under the torches, for shadow LOD
var _atlas: Texture2D = null  # the kit ships 26 identical copies of it

func build() -> Dictionary:
	for r in ROOMS:
		for x in range(r.position.x, r.end.x):
			for z in range(r.position.y, r.end.y):
				_cells[Vector2i(x, z)] = true
	_origin = Vector3(12 * CELL, 0, 12 * CELL)
	for i in ROOMS.size():
		var r: Rect2i = ROOMS[i]
		var a := cell_world(r.position.x, r.position.y) - Vector3(CELL * 0.5, 0, CELL * 0.5)
		var b := cell_world(r.end.x - 1, r.end.y - 1) + Vector3(CELL * 0.5, 0, CELL * 0.5)
		_room_rects.append(Rect2(a.x, a.z, b.x - a.x, b.z - a.z))
		_data.append({ "floors": {}, "props": {}, "colliders": [] })
		for x in range(r.position.x, r.end.x):
			for z in range(r.position.y, r.end.y):
				_room_of[Vector2i(x, z)] = i
	_make_geometry()
	_build_ground()
	# the spawn room is there before the first frame; the rest streams in
	warm(cell_world(11, 20), LOAD_RADIUS, true)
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

# ------------------------------------------------------------ generation

func _make_geometry() -> void:
	# The per-cell work (floor piece, wall placement, collision boxes) is pure
	# math with no scene-tree access, so it is split by room and handed to the
	# worker pool instead of blocking the main thread. Anything the threads
	# write goes into their own dictionary and is merged here afterwards.
	var groups := _cells_by_room()
	var results: Array = []
	results.resize(groups.size())
	var mutex := Mutex.new()
	var tasks: Array[int] = []
	for i in groups.size():
		var cells: Array = groups[i]
		if cells.is_empty():
			continue
		var idx := i
		var batch := cells
		tasks.append(WorkerThreadPool.add_task(func() -> void:
			var part := _gen_cells(batch)
			mutex.lock()
			results[idx] = part
			mutex.unlock()))
	for t in tasks:
		WorkerThreadPool.wait_for_task_completion(t)
	for i in results.size():
		if results[i] != null:
			_merge_room(i, results[i])

	# --- arena pillars every four cells, so the fight has cover
	for cx in range(6, 18, 4):
		for cz in range(4, 10, 4):
			var room := _room_at(cx, cz)
			_add(room, "props", "pillar", Transform3D(Basis(), cell_world(cx, cz)))
			_add_box_collision(room, cell_world(cx, cz) + Vector3(0, 2, 0), Vector3(1.5, 4.0, 1.5))
	for cx in [5, 9, 13, 17]:
		_add(_room_at(cx, 3), "props", "torch_lit",
			Transform3D(Basis().rotated(Vector3.UP, PI), cell_world(cx, 3) + Vector3(0, 1.2, -1.7)))
	_add(_room_at(9, 20), "props", "torch_lit", Transform3D(Basis(), cell_world(9, 20) + Vector3(0, 0.4, -1.7)))
	_add(_room_at(13, 20), "props", "torch_lit", Transform3D(Basis(), cell_world(13, 20) + Vector3(0, 0.4, -1.7)))
	# The entrance hall used to be pitch black around the player: two more lit
	# torches flank the start, plus one behind it, so the first room reads.
	for spot in [Vector3(10, 0, 20), Vector3(12, 0, 20), Vector3(11, 0, 21)]:
		var cx := int(spot.x)
		var cz := int(spot.z)
		_add(_room_at(cx, cz), "props", "torch_lit", Transform3D(Basis(), cell_world(cx, cz) + Vector3(0, 0.4, 0.4)))
	# A soft fill for the entrance hall: torches alone left the first room the
	# player sees at nearly black, which read as a bug rather than mood.
	var fill := OmniLight3D.new()
	fill.name = "EntranceFill"
	fill.position = cell_world(11, 20) + Vector3(0, 5.0, 0)
	fill.omni_range = 30.0
	fill.light_energy = 0.55
	fill.light_color = Color(0.62, 0.68, 0.95)
	fill.shadow_enabled = false
	add_child(fill)
	# treasure room on the east
	var chest_room := _room_at(22, 16)
	_add(chest_room, "props", "chest_gold", Transform3D(Basis().rotated(Vector3.UP, PI * 0.5), cell_world(22, 16)))
	_add_box_collision(chest_room, cell_world(22, 16) + Vector3(0, 0.65, 0), Vector3(1.7, 1.3, 1.45), PI * 0.5)
	_add(chest_room, "props", "barrel_large", Transform3D(Basis(), cell_world(21, 18)))
	_add(chest_room, "props", "crates_stacked", Transform3D(Basis(), cell_world(22, 19)))
	_add(chest_room, "props", "table_long", Transform3D(Basis().rotated(Vector3.UP, PI * 0.5), cell_world(21, 15)))
	_add(chest_room, "props", "banner_red", Transform3D(Basis(), cell_world(20, 17) + Vector3(0, 0.6, 1.6)))
	# training chamber on the west
	var train_room := _room_at(2, 17)
	_add(train_room, "props", "chest", Transform3D(Basis(), cell_world(1, 19)))
	_add(train_room, "props", "rubble_large", Transform3D(Basis(), cell_world(2, 18)))
	_add(train_room, "props", "keg", Transform3D(Basis(), cell_world(1, 16)))
	# dressing along the hall
	var hall := _room_at(10, 17)
	_add(hall, "props", "banner_red", Transform3D(Basis(), cell_world(9, 15) + Vector3(0, 0.6, 1.6)))
	_add(hall, "props", "banner_red", Transform3D(Basis(), cell_world(14, 15) + Vector3(0, 0.6, 1.6)))
	_add(hall, "props", "chair", Transform3D(Basis(), cell_world(14, 20)))
	_add(hall, "props", "barrel_large", Transform3D(Basis(), cell_world(8, 15)))

## Cheap "baked lightmap": a corner tile gets darker, everything gets a small
## hash-based tint that never changes.
func _baked_tile_color(xf: Transform3D) -> Color:
	var cx := int(round((xf.origin.x + _origin.x - CELL * 0.5) / CELL))
	var cz := int(round((xf.origin.z + _origin.z - CELL * 0.5) / CELL))
	var walls := 0
	for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		if not _is_floor(cx + d.x, cz + d.y):
			walls += 1
	var shade := 1.0 - float(walls) * 0.08
	var h := absi((cx * 92837111) ^ (cz * 689287499)) % 100
	shade *= 0.94 + float(h) * 0.0006
	shade = clampf(shade, 0.55, 1.0)
	return Color(shade, shade, shade, 1.0)

func _room_at(cx: int, cz: int) -> int:
	return _room_of.get(Vector2i(cx, cz), 0)

func _wall_at(room: int, pos: Vector3, yaw: float) -> void:
	_add(room, "floors", "wall", Transform3D(Basis().rotated(Vector3.UP, yaw), pos))
	_add_box_collision(room, pos + Vector3(0, 2, 0), Vector3(4.0, 4.0, 0.8), yaw)

## Worker-thread side of the generation: writes into a private dictionary.
func _gen_cells(cells: Array) -> Dictionary:
	var part := {"floors": {}, "props": {}, "colliders": []}
	for c in cells:
		var p := cell_world(c.x, c.y)
		var roll := absi((c.x * 73856093) ^ (c.y * 19349663)) % 100
		var piece := "floor_tile_large"
		if roll < 8:
			piece = "floor_tile_large_rocks"
		elif roll < 12:
			piece = "floor_dirt_large"
		_part_add(part, "floors", piece, Transform3D(Basis(), p))
		# walls grow where the floor stops, so rooms and corridors close up
		if not _is_floor(c.x, c.y - 1):
			_part_wall(part, p + Vector3(0, 0, -CELL * 0.5), 0.0)
		if not _is_floor(c.x, c.y + 1):
			_part_wall(part, p + Vector3(0, 0, CELL * 0.5), 0.0)
		if not _is_floor(c.x - 1, c.y):
			_part_wall(part, p + Vector3(-CELL * 0.5, 0, 0), PI * 0.5)
		if not _is_floor(c.x + 1, c.y) and not OPEN_EAST.has(c):
			_part_wall(part, p + Vector3(CELL * 0.5, 0, 0), PI * 0.5)
	return part

func _part_add(part: Dictionary, bucket: String, piece: String, xf: Transform3D) -> void:
	var dict: Dictionary = part[bucket]
	if not dict.has(piece):
		dict[piece] = []
	dict[piece].append(xf)

func _part_wall(part: Dictionary, pos: Vector3, yaw: float) -> void:
	_part_add(part, "floors", "wall", Transform3D(Basis().rotated(Vector3.UP, yaw), pos))
	part["colliders"].append([pos + Vector3(0, 2, 0), Vector3(4.0, 4.0, 0.8), yaw])

func _cells_by_room() -> Array:
	var groups: Array = []
	for i in ROOMS.size():
		groups.append([])
	for key in _cells.keys():
		var c: Vector2i = key
		groups[_room_of.get(c, 0)].append(c)
	return groups

func _merge_room(room: int, part: Dictionary) -> void:
	for bucket in ["floors", "props"]:
		var src: Dictionary = part[bucket]
		var dst: Dictionary = _data[room][bucket]
		for piece in src.keys():
			if not dst.has(piece):
				dst[piece] = []
			dst[piece].append_array(src[piece])
	for box in part["colliders"]:
		_data[room]["colliders"].append(box)

func _add(room: int, bucket: String, piece: String, xf: Transform3D) -> void:
	var dict: Dictionary = _data[room][bucket]
	if not dict.has(piece):
		dict[piece] = []
	dict[piece].append(xf)

func _add_box_collision(room: int, pos: Vector3, size: Vector3, yaw := 0.0) -> void:
	_data[room]["colliders"].append([pos, size, yaw])

# ------------------------------------------------------------- streaming

## Registers the reaper used to free rooms without a hitch.
func set_reaper(reaper: Node) -> void:
	_reaper = reaper

## Called from the game every few frames with the player position.
func stream_update(pos: Vector3) -> void:
	for i in _room_rects.size():
		var d := _rect_distance(i, pos)
		if d <= LOAD_RADIUS:
			if not _loaded.has(i) and not _pending.has(i):
				_pending.append(i)
		elif d > KEEP_RADIUS and _loaded.has(i):
			_unload(i)

## Loading screen version: everything nearby exists before play starts.
func warm(pos: Vector3, radius: float, sync: bool) -> void:
	for i in _room_rects.size():
		if _rect_distance(i, pos) <= radius and not _loaded.has(i):
			_pending.append(i)
	if sync:
		while not _pending.is_empty():
			_load_room(_pending.pop_front())

func loaded_rooms() -> int:
	return _loaded.size()

func pending_rooms() -> int:
	return _pending.size()

func _rect_distance(i: int, p: Vector3) -> float:
	var r: Rect2 = _room_rects[i]
	var cx := clampf(p.x, r.position.x, r.end.x)
	var cz := clampf(p.z, r.position.y, r.end.y)
	return Vector2(p.x - cx, p.z - cz).length()

func _process(_delta: float) -> void:
	# one room per frame: streaming happens while the player walks
	if not _pending.is_empty():
		_load_room(_pending.pop_front())

func _load_room(i: int) -> void:
	if _loaded.has(i):
		return
	var root := Node3D.new()
	root.name = "Room%d" % i
	add_child(root)
	var data: Dictionary = _data[i]
	for piece in data["floors"]:
		_spawn_multimesh(root, piece, data["floors"][piece])
	for piece in data["props"]:
		_spawn_multimesh(root, piece, data["props"][piece])
		if piece.begins_with("torch"):
			for xf in data["props"][piece]:
				_add_torch_light(root, xf)
	for c in data["colliders"]:
		_add_room_collision(root, c[0], c[1], c[2])
	_add_lod_proxy(i, root)
	_add_reflection_probe(i, root)
	_loaded[i] = root

## One reflection probe per big room, rendered once: the metal on weapons and
## helmets reflects the room without any real-time SSR cost.
func _add_reflection_probe(i: int, root: Node3D) -> void:
	var r: Rect2 = _room_rects[i]
	if r.size.x * r.size.y < 64.0:
		return
	var probe := ReflectionProbe.new()
	probe.update_mode = ReflectionProbe.UPDATE_ONCE
	probe.size = Vector3(r.size.x, 6.0, r.size.y)
	probe.position = Vector3(r.get_center().x, 2.0, r.get_center().y)
	probe.box_projection = true
	probe.interior = true
	probe.enable_shadows = false
	probe.max_distance = 40.0
	probe.intensity = 0.8
	root.add_child(probe)

## Far rooms drop to one flat box instead of hundreds of textured tiles.
func _add_lod_proxy(i: int, root: Node3D) -> void:
	var r: Rect2 = _room_rects[i]
	var box := BoxMesh.new()
	box.size = Vector3(r.size.x, 0.2, r.size.y)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = box
	mm.instance_count = 1
	mm.set_instance_transform(0, Transform3D(Basis(), Vector3(r.get_center().x, -0.1, r.get_center().y)))
	var mmi := MultiMeshInstance3D.new()
	mmi.name = "LOD"
	mmi.multimesh = mm
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(0.3, 0.32, 0.38)
	mmi.material_override = mat
	mmi.visibility_range_begin = DETAIL_RANGE
	mmi.visibility_range_end = COARSE_RANGE
	root.add_child(mmi)

## Cheap occlusion culling: a room whose sample points are all behind walls is
## hidden even though it is inside the streaming radius.
func update_visibility(cam_pos: Vector3) -> void:
	if _loaded.is_empty():
		return
	var space := get_world_3d().direct_space_state
	for i in _loaded.keys():
		var node: Node3D = _loaded[i]
		if node == null or not is_instance_valid(node):
			continue
		node.visible = _room_seen(i, cam_pos, space)

func _room_seen(i: int, cam_pos: Vector3, space: PhysicsDirectSpaceState3D) -> bool:
	var r: Rect2 = _room_rects[i]
	var pts := [
		Vector3(r.get_center().x, 1.0, r.get_center().y),
		Vector3(r.position.x + 0.6, 1.2, r.position.y + 0.6),
		Vector3(r.end.x - 0.6, 1.2, r.end.y - 0.6),
		Vector3(r.position.x + 0.6, 1.2, r.end.y - 0.6),
		Vector3(r.end.x - 0.6, 1.2, r.position.y + 0.6),
	]
	for p in pts:
		var q := PhysicsRayQueryParameters3D.create(cam_pos, p, 1)
		if space.intersect_ray(q).is_empty():
			return true
	return false

func _unload(i: int) -> void:
	var node: Node3D = _loaded.get(i)
	_loaded.erase(i)
	if node == null or not is_instance_valid(node):
		return
	if _reaper != null and is_instance_valid(_reaper):
		_reaper.enqueue(node)
	else:
		node.queue_free()

## Meshes are loaded once and shared by every room: the kit uses one atlas.
func _mesh_for(piece: String) -> Mesh:
	if _cache.has(piece):
		return _cache[piece]
	var scene: PackedScene = load(K + piece + ".glb")
	if scene == null:
		push_warning("missing map piece " + piece)
		return null
	var node: Node3D = scene.instantiate()
	var src: MeshInstance3D = node.find_child("*", true, false) as MeshInstance3D
	if src == null:
		for m in node.find_children("*", "MeshInstance3D", true, false):
			src = m
			break
	var mesh: Mesh = null
	if src != null:
		mesh = src.mesh
	node.free()
	_cache[piece] = mesh
	return mesh

## The 26 GLBs carry byte-identical copies of one 1024 atlas (checked with
## md5), so every room samples the same texture: 26 textures -> 1 in VRAM.
func _shared_atlas() -> Texture2D:
	if _atlas == null:
		_atlas = load(K + "chest_dungeon_texture.png")
	return _atlas

func _material_for(piece: String, mesh: Mesh) -> Material:
	if _mats.has(piece):
		return _mats[piece]
	var src: Material = mesh.surface_get_material(0) if mesh.get_surface_count() > 0 else null
	if src == null:
		_mats[piece] = null
		return null
	var mat: StandardMaterial3D = src.duplicate()
	mat.albedo_texture = _shared_atlas()
	# per-instance colours carry the baked shading (see _bake_tile_colors)
	mat.vertex_color_use_as_albedo = true
	_mats[piece] = mat
	return mat

## One MultiMeshInstance3D per piece type keeps the draw calls low on a phone.
## Torches get a cheap point light with shadows off; the game turns shadows on
## only for the two nearest ones.
func _add_torch_light(root: Node3D, xf: Transform3D) -> void:
	var light := OmniLight3D.new()
	light.position = xf.origin + Vector3(0, 0.4, 0)
	light.omni_range = 9.0
	light.light_energy = 1.9
	light.light_color = Color(1.0, 0.72, 0.42)
	light.shadow_enabled = false
	light.distance_fade_enabled = true
	light.distance_fade_begin = 18.0
	light.distance_fade_length = 8.0
	root.add_child(light)
	_torch_lights.append(light)

func torch_lights() -> Array:
	var live: Array = []
	for l in _torch_lights:
		if is_instance_valid(l):
			live.append(l)
	_torch_lights = live
	return _torch_lights

func _spawn_multimesh(root: Node3D, piece: String, xfs: Array) -> void:
	var mesh := _mesh_for(piece)
	if mesh == null:
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	var baked := piece.begins_with("floor")
	if baked:
		# must be set before the instance count exists
		mm.use_colors = true
	mm.instance_count = xfs.size()
	for i in xfs.size():
		mm.set_instance_transform(i, xfs[i])
	if baked:
		# baked light: darker tiles against walls, plus a little variation,
		# stored per instance once instead of lit every frame
		for i in xfs.size():
			mm.set_instance_color(i, _baked_tile_color(xfs[i]))
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = _material_for(piece, mesh)
	# distance LOD: tiles vanish past DETAIL_RANGE, the room's LOD box stays
	mmi.visibility_range_end = DETAIL_RANGE
	mmi.name = piece
	root.add_child(mmi)

func _add_room_collision(root: Node3D, pos: Vector3, size: Vector3, yaw := 0.0) -> void:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	body.position = pos
	body.rotation.y = yaw
	root.add_child(body)

## One physics plane under everything: tiles are visual only, this is what the
## player actually stands on. It never unloads, so walking never falls through.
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
