extends Node3D
## Open world around the dungeon: rolling hills, scattered trees and rocks on a
## 16 m chunk grid, streamed around the player so only what is close costs RAM.
##
## Ground near the dungeon stays just below the tile floor (no z-fighting, and
## the exit tunnel steps down onto the grass). Nothing here allocates per frame:
## chunks are built from a hash, never from a scene file.

const CHUNK := 16.0
const CELLS := 16                     ## 16x16 quads per chunk -> 1 m cells
const SPAN := 24                      ## chunks each side of the origin
const LOAD := 3                       ## chunk radius kept in the tree
const KEEP := 5                       ## drop beyond this many chunks
const FLOOR_DROP := -0.25             ## ground level under the dungeon
const HILL_START := 48.0              ## metres past the dungeon box where hills rise

## Three bands along +X, the direction the dungeon tunnel opens:
##   barren sand (dungeon + training maze) -> forest -> medieval city.
const FOREST_X := 146.0
const CITY_X := 252.0
const CITY_END := 350.0
const MAZE_X := 74.0
const MAZE_END := 140.0

var _chunks := {}
var _player: Node3D
var _timer := 0.0
var _last := Vector2i(-999, -999)

## Shared meshes/materials, so every chunk reuses one allocation.
var _trunk_mesh: Mesh
var _crown_mesh: Mesh
var _rock_mesh: Mesh
var _bone_mesh: Mesh
var _grass_mat: StandardMaterial3D
var _wood_mat: StandardMaterial3D
var _leaf_mat: StandardMaterial3D
var _rock_mat: StandardMaterial3D
var _sand_mat: StandardMaterial3D
var _stone_mat: StandardMaterial3D
var _bone_mat: StandardMaterial3D

func setup(pl: Node3D) -> void:
	_player = pl
	_build_shared()
	set_process(true)
	_refresh(true)

func _build_shared() -> void:
	_grass_mat = StandardMaterial3D.new()
	_grass_mat.albedo_color = Color(0.27, 0.34, 0.21)
	_grass_mat.roughness = 1.0

	_wood_mat = StandardMaterial3D.new()
	_wood_mat.albedo_color = Color(0.16, 0.13, 0.10)

	_leaf_mat = StandardMaterial3D.new()
	_leaf_mat.albedo_color = Color(0.16, 0.28, 0.18)
	_leaf_mat.roughness = 1.0

	_rock_mat = StandardMaterial3D.new()
	_rock_mat.albedo_color = Color(0.20, 0.20, 0.22)
	_rock_mat.roughness = 1.0

	# Barren waste: dry sand and dust, no green anywhere near the maze.
	_sand_mat = StandardMaterial3D.new()
	_sand_mat.albedo_color = Color(0.31, 0.25, 0.17)
	_sand_mat.roughness = 1.0

	# City ground: trodden earth with stone dust.
	_stone_mat = StandardMaterial3D.new()
	_stone_mat.albedo_color = Color(0.22, 0.21, 0.20)
	_stone_mat.roughness = 1.0
	_bone_mat = StandardMaterial3D.new()
	_bone_mat.albedo_color = Color(0.42, 0.40, 0.34)
	_bone_mat.roughness = 0.9

	var trunk := CylinderMesh.new()
	trunk.top_radius = 0.16
	trunk.bottom_radius = 0.24
	trunk.height = 2.6
	trunk.radial_segments = 5
	trunk.rings = 1
	trunk.material = _wood_mat
	_trunk_mesh = trunk

	var crown := CylinderMesh.new()
	crown.top_radius = 0.05
	crown.bottom_radius = 1.35
	crown.height = 3.2
	crown.radial_segments = 6
	crown.rings = 1
	crown.material = _leaf_mat
	_crown_mesh = crown

	var rock := SphereMesh.new()
	rock.radius = 0.7
	rock.height = 0.9
	rock.radial_segments = 6
	rock.rings = 3
	rock.material = _rock_mat
	_rock_mesh = rock

	var bone := SphereMesh.new()
	bone.radius = 0.34
	bone.height = 0.42
	bone.radial_segments = 5
	bone.rings = 3
	bone.material = _bone_mat
	_bone_mesh = bone

## Cheap deterministic height: two long swells plus a ripple, held flat around
## the whole dungeon footprint so the exit tunnel meets the grass level.
func height_at(x: float, z: float) -> float:
	var flat := _flat(x, z)
	# Dunes outside the flats: low in the waste, tall in the forest, gentle at
	# the city walls. Same noise, three amplitudes, so it costs nothing extra.
	var amp := 1.15
	if x >= FOREST_X and x < CITY_X:
		amp = 2.5
	elif x >= CITY_X:
		amp = 0.55
	var h := (sin(x * 0.032) + cos(z * 0.028) + sin((x + z) * 0.017) * 0.7) * amp
	h += sin(x * 0.12) * cos(z * 0.1) * 0.35 * amp
	return (FLOOR_DROP + h) * (1.0 - flat)

## 1 where the ground must be dead flat (dungeon, maze plateau, city plaza),
## fading to 0 over ~20 m so the seams never show as a cliff.
func _flat(x: float, z: float) -> float:
	var f := _box_flat(x, z, -50.0, 70.0, -50.0, 46.0)
	f = maxf(f, _box_flat(x, z, MAZE_X, MAZE_END + 4.0, -36.0, 36.0))
	f = maxf(f, _box_flat(x, z, CITY_X, CITY_END + 6.0, -80.0, 80.0))
	return f

func _box_flat(x: float, z: float, x0: float, x1: float, z0: float, z1: float) -> float:
	var dx := maxf(maxf(x0 - x, x - x1), 0.0)
	var dz := maxf(maxf(z0 - z, z - z1), 0.0)
	return 1.0 - smoothstep(0.0, 22.0, sqrt(dx * dx + dz * dz))

## 0 barren waste, 1 forest, 2 city — picked from the chunk centre.
func biome_at(x: float) -> int:
	if x >= CITY_X:
		return 2
	if x >= FOREST_X:
		return 1
	return 0

func _process(delta: float) -> void:
	_timer += delta
	if _timer < 0.3:
		return
	_timer = 0.0
	_refresh(false)

func _refresh(force: bool) -> void:
	if _player == null or not is_instance_valid(_player):
		return
	var p := _player.global_position
	var c := Vector2i(floori(p.x / CHUNK), floori(p.z / CHUNK))
	if not force and c == _last:
		return
	_last = c
	for dz in range(-LOAD, LOAD + 1):
		for dx in range(-LOAD, LOAD + 1):
			var key := Vector2i(c.x + dx, c.y + dz)
			if _chunks.has(key):
				continue
			_build_chunk(key)
	var drop: Array = []
	for key: Vector2i in _chunks:
		if absi(key.x - c.x) > KEEP or absi(key.y - c.y) > KEEP:
			drop.append(key)
	for key: Vector2i in drop:
		var n: Node3D = _chunks[key]
		_chunks.erase(key)
		n.queue_free()

func _build_chunk(key: Vector2i) -> void:
	var root := Node3D.new()
	root.name = "Chunk_%d_%d" % [key.x, key.y]
	root.position = Vector3(key.x * CHUNK, 0.0, key.y * CHUNK)

	var hs := _heights(key)
	var biome := biome_at((float(key.x) + 0.5) * CHUNK)
	var mi := MeshInstance3D.new()
	mi.mesh = _chunk_mesh(hs, biome)
	# The ground never casts: at a low moon angle its own shadow map showed as
	# dark diagonal stripes across the hills. Props still cast their shadows.
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)

	# HeightMapShape3D, not a trimesh: it is the cheap, exact collider for a
	# grid and it survives streaming far better than a 512-triangle concave.
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var hm := HeightMapShape3D.new()
	hm.map_width = CELLS + 1
	hm.map_depth = CELLS + 1
	hm.map_data = hs
	cs.shape = hm
	cs.position = Vector3(CHUNK * 0.5, 0.0, CHUNK * 0.5)
	body.add_child(cs)
	root.add_child(body)

	var rnd := absi((key.x * 73856093) ^ (key.y * 19349663))
	var cx := (float(key.x) + 0.5) * CHUNK
	if biome == 1:
		# forest: thick canopy raised above head height, boulders between trunks
		var trees := 4 + rnd % 4
		_scatter(root, key, _trunk_mesh, trees, 1.15, 1.6, rnd)
		_scatter(root, key, _crown_mesh, trees, 0.85, 1.2, rnd, 4.6)
		var rocks := (rnd / 7) % 3
		if rocks > 0:
			_scatter(root, key, _rock_mesh, rocks, 0.5, 1.2, rnd + 11)
	elif biome == 2:
		# city: bare earth, only the odd boulder outside the walls
		if cx > CITY_END + 4.0:
			_scatter(root, key, _rock_mesh, 1 + (rnd / 7) % 2, 0.5, 1.4, rnd + 11)
	else:
		# barren waste: no trees at all, just rubble and the bones of old wars
		var rocks := 2 + (rnd / 7) % 3
		_scatter(root, key, _rock_mesh, rocks, 0.5, 1.6, rnd + 11)
		if cx > 54.0 and cx < MAZE_X - 6.0 and (rnd % 3) == 0:
			_scatter(root, key, _bone_mesh, 1 + rnd % 3, 0.6, 1.1, rnd + 23)

	add_child(root)
	_chunks[key] = root

## One MultiMesh per prop kind per chunk: four draw calls a chunk, not forty.
func _scatter(root: Node3D, key: Vector2i, mesh: Mesh, count: int, lo: float, hi: float, salt: int, lift := 0.0) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = count
	for i in count:
		var h := absi((salt * 1103515245 + i * 12345) % 10007)
		var ox := float(h % 100) / 100.0 * CHUNK
		var oz := float((h / 100) % 100) / 100.0 * CHUNK
		var wx := key.x * CHUNK + ox
		var wz := key.y * CHUNK + oz
		var s := lerpf(lo, hi, float((h / 7) % 50) / 50.0)
		var b := Basis().scaled(Vector3(s, s, s)).rotated(Vector3.UP, float(h % 360) * 0.01745)
		mm.set_instance_transform(i, Transform3D(b, Vector3(ox, height_at(wx, wz) + lift * s, oz)))
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mmi)

## Sample grid shared by the mesh and the collider, so they can never disagree.
func _heights(key: Vector2i) -> PackedFloat32Array:
	var step := CHUNK / float(CELLS)
	var bx := key.x * CHUNK
	var bz := key.y * CHUNK
	var hs := PackedFloat32Array()
	hs.resize((CELLS + 1) * (CELLS + 1))
	for iz in CELLS + 1:
		for ix in CELLS + 1:
			hs[iz * (CELLS + 1) + ix] = height_at(bx + ix * step, bz + iz * step)
	return hs

func _chunk_mesh(hs: PackedFloat32Array, biome: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	if biome == 1:
		st.set_material(_grass_mat)
	elif biome == 2:
		st.set_material(_stone_mat)
	else:
		st.set_material(_sand_mat)
	var step := CHUNK / float(CELLS)
	for iz in CELLS:
		for ix in CELLS:
			var i0 := iz * (CELLS + 1) + ix
			var i1 := i0 + 1
			var i2 := i0 + (CELLS + 1)
			var i3 := i2 + 1
			var x0 := ix * step
			var z0 := iz * step
			var x1 := x0 + step
			var z1 := z0 + step
			# Godot treats clockwise as the front face: reversed from the maths
			# winding so the ground is visible from above. The heights must belong
			# to the corner they are drawn at, or every cell twists and the
			# surface shows diagonal cracks.
			_tri(st, Vector3(x0, hs[i0], z0), Vector3(x1, hs[i3], z1), Vector3(x0, hs[i2], z1))
			_tri(st, Vector3(x0, hs[i0], z0), Vector3(x1, hs[i1], z0), Vector3(x1, hs[i3], z1))
	st.generate_normals()
	return st.commit()

func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	for v in [a, b, c]:
		st.add_vertex(v)
