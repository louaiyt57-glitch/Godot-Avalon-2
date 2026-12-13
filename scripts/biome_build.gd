extends Node
## Static props for the open world bands: the training maze and the medieval
## city. Everything is merged into a handful of ArrayMesh surfaces (one draw
## call per material) with one StaticBody holding plain box shapes, so the maze
## and the whole town cost a few draw calls and no per-frame work.

const WALL_MAT := Color(0.31, 0.27, 0.22)
const FLOOR_MAT := Color(0.24, 0.21, 0.18)
const CEIL_MAT := Color(0.13, 0.12, 0.11)
const HOUSE_MAT := Color(0.46, 0.40, 0.31)
const ROOF_MAT := Color(0.34, 0.16, 0.12)
const STONE_MAT := Color(0.36, 0.35, 0.33)
const WINDOW_MAT := Color(1.0, 0.72, 0.35)

## One quad, wound CCW seen from the front, added to a surface list.
class Surf:
	var st: SurfaceTool
	func _init(color: Color, emission := 0.0) -> void:
		var m := StandardMaterial3D.new()
		m.albedo_color = color
		m.roughness = 0.95
		if emission > 0.0:
			m.emission_enabled = true
			m.emission = color
			m.emission_energy_multiplier = emission
			m.albedo_color = color.darkened(0.35)
		st = SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_material(m)

	func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
		# a-b-c and a-c-d, both counter-clockwise from the visible side
		for v in [a, b, c, a, c, d]:
			st.add_vertex(v)

	func box(center: Vector3, size: Vector3) -> void:
		var h := size * 0.5
		var p := [
			center + Vector3(-h.x, -h.y, -h.z), center + Vector3(h.x, -h.y, -h.z),
			center + Vector3(h.x, h.y, -h.z), center + Vector3(-h.x, h.y, -h.z),
			center + Vector3(-h.x, -h.y, h.z), center + Vector3(h.x, -h.y, h.z),
			center + Vector3(h.x, h.y, h.z), center + Vector3(-h.x, h.y, h.z),
		]
		quad(p[4], p[5], p[6], p[7])   # +z
		quad(p[1], p[0], p[3], p[2])   # -z
		quad(p[5], p[1], p[2], p[6])   # +x
		quad(p[0], p[4], p[7], p[3])   # -x
		quad(p[7], p[6], p[2], p[3])   # +y
		quad(p[0], p[1], p[5], p[4])   # -y

	## A pitched roof: two slabs leaning into each other along X.
	func roof(center: Vector3, size: Vector3, rise: float) -> void:
		var h := size * 0.5
		var top := center + Vector3(0, rise, 0)
		for side in [-1.0, 1.0]:
			var zo: float = side * h.z
			var ez := center + Vector3(0, 0, zo)
			var a := ez + Vector3(-h.x, -h.y, 0)
			var b := ez + Vector3(h.x, -h.y, 0)
			var c := top + Vector3(h.x, 0, 0)
			var d := top + Vector3(-h.x, 0, 0)
			if side > 0.0:
				quad(a, b, c, d)
			else:
				quad(b, a, d, c)

	func commit() -> ArrayMesh:
		st.generate_normals()
		return st.commit()

static func _add_mesh(parent: Node3D, mesh: Mesh, name: String) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = name
	mi.mesh = mesh
	parent.add_child(mi)
	return mi

static func _box_shape(body: StaticBody3D, center: Vector3, size: Vector3) -> void:
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = size
	cs.shape = sh
	cs.position = center
	body.add_child(cs)

## Training maze on the barren plateau. Returns the open cell centres so the
## caller can put skeletons in them, plus the middle cell for the lich.
static func build_maze(parent: Node3D, x0: float, z0: float, cells: int, cell: float, wall_h: float, ceil_y: float) -> Dictionary:
	var root := Node3D.new()
	root.name = "TrainingMaze"
	parent.add_child(root)

	var walls := Surf.new(WALL_MAT)
	var floor_s := Surf.new(FLOOR_MAT)
	var ceil_s := Surf.new(CEIL_MAT)
	var body := StaticBody3D.new()
	body.name = "MazeBody"
	root.add_child(body)

	var span := cell * float(cells)
	var t := 0.7                      # wall thickness
	# floor slab (the terrain below is flat, this just gives it a stone read)
	floor_s.box(Vector3(span * 0.5, -0.12, span * 0.5), Vector3(span, 0.24, span))
	# ...and a real collider: the terrain under the maze is only streamed near
	# the player, so without this the skeletons spawned here fall through the
	# world before the player ever reaches the entrance.
	_box_shape(body, Vector3(span * 0.5, -0.12, span * 0.5), Vector3(span, 0.24, span))

	# --- perfect maze: recursive backtracker on a cells x cells grid ---
	var rnd := RandomNumberGenerator.new()
	rnd.seed = 20261128
	var open_e := []                   # open[r][c] = bitmask N E S W
	open_e.resize(cells)
	for r in cells:
		var row := []
		row.resize(cells)
		row.fill(0)
		open_e[r] = row
	var stack: Array = [Vector2i(0, cells / 2)]
	var seen := {}
	seen[Vector2i(0, cells / 2)] = true
	var dirs := [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]
	var bits := [1, 2, 4, 8]
	while not stack.is_empty():
		var cur: Vector2i = stack.back()
		var options: Array = []
		for i in 4:
			var nx: int = cur.x + dirs[i].x
			var nz: int = cur.y + dirs[i].y
			if nx < 0 or nz < 0 or nx >= cells or nz >= cells:
				continue
			if seen.has(Vector2i(nx, nz)):
				continue
			options.append(i)
		if options.is_empty():
			stack.pop_back()
			continue
		var pick: int = options[rnd.randi() % options.size()]
		var nb: Vector2i = cur + dirs[pick]
		open_e[cur.y][cur.x] |= bits[pick]
		open_e[nb.y][nb.x] |= bits[(pick + 2) % 4]
		seen[nb] = true
		stack.append(nb)
	# entrance (west, middle row) and exit (east, middle row) forced open
	var mid: int = cells / 2
	open_e[mid][0] |= 8
	open_e[mid][cells - 1] |= 2

	# One closed east edge, away from the exit, becomes the secret door: that
	# stretch of wall is replaced by a doorway, and a sealed alcove is built
	# beyond it. The caller plugs the doorway with an illusory wall.
	var secret_r := -1
	for k in range(1, cells):
		var rr: int = (mid + k) % cells
		if rr == mid:
			continue
		if (open_e[rr][cells - 1] & 2) == 0:
			secret_r = rr
			break
	const DOOR_OPEN := 5.0
	const DOOR_H := 3.5
	const ROOM_W := 6.5
	const ROOM_L := 6.4
	var secret_cz := (float(secret_r) + 0.5) * cell if secret_r >= 0 else 0.0

	# --- walls for every closed edge ---
	for r in cells:
		for c in cells:
			var bx := float(c) * cell
			var bz := float(r) * cell
			var m: int = open_e[r][c]
			if (m & 1) == 0:    # north (z-)
				walls.box(Vector3(bx + cell * 0.5, wall_h * 0.5, bz), Vector3(cell + t, wall_h, t))
				_box_shape(body, Vector3(bx + cell * 0.5, wall_h * 0.5, bz), Vector3(cell + t, wall_h, t))
			if (m & 8) == 0:    # west (x-)
				walls.box(Vector3(bx, wall_h * 0.5, bz + cell * 0.5), Vector3(t, wall_h, cell + t))
				_box_shape(body, Vector3(bx, wall_h * 0.5, bz + cell * 0.5), Vector3(t, wall_h, cell + t))
			if r == cells - 1 and (m & 4) == 0:
				walls.box(Vector3(bx + cell * 0.5, wall_h * 0.5, bz + cell), Vector3(cell + t, wall_h, t))
				_box_shape(body, Vector3(bx + cell * 0.5, wall_h * 0.5, bz + cell), Vector3(cell + t, wall_h, t))
			if c == cells - 1 and (m & 2) == 0 and r != secret_r:
				walls.box(Vector3(bx + cell, wall_h * 0.5, bz + cell * 0.5), Vector3(t, wall_h, cell + t))
				_box_shape(body, Vector3(bx + cell, wall_h * 0.5, bz + cell * 0.5), Vector3(t, wall_h, cell + t))

	if secret_r >= 0:
		# Piers and a header stay where that whole wall used to be, leaving a
		# 5 m x 3.5 m doorway; the alcove sits beyond it, cut off from the maze.
		var edge := cell + t
		var pier := (edge - DOOR_OPEN) * 0.5
		for s in [-1.0, 1.0]:
			var pz: float = secret_cz + s * (DOOR_OPEN * 0.5 + pier * 0.5)
			walls.box(Vector3(span, wall_h * 0.5, pz), Vector3(t, wall_h, pier))
			_box_shape(body, Vector3(span, wall_h * 0.5, pz), Vector3(t, wall_h, pier))
		var head_h := wall_h - DOOR_H
		walls.box(Vector3(span, DOOR_H + head_h * 0.5, secret_cz), Vector3(t, head_h, DOOR_OPEN))
		_box_shape(body, Vector3(span, DOOR_H + head_h * 0.5, secret_cz), Vector3(t, head_h, DOOR_OPEN))
		var rcx: float = span + ROOM_W * 0.5
		floor_s.box(Vector3(rcx, -0.12, secret_cz), Vector3(ROOM_W, 0.24, ROOM_L))
		_box_shape(body, Vector3(rcx, -0.12, secret_cz), Vector3(ROOM_W, 0.24, ROOM_L))
		walls.box(Vector3(span + ROOM_W + 0.35, wall_h * 0.5, secret_cz), Vector3(t, wall_h, ROOM_L + t))
		_box_shape(body, Vector3(span + ROOM_W + 0.35, wall_h * 0.5, secret_cz), Vector3(t, wall_h, ROOM_L + t))
		for s in [-1.0, 1.0]:
			var sz: float = secret_cz + s * (ROOM_L * 0.5 + 0.35)
			walls.box(Vector3(rcx, wall_h * 0.5, sz), Vector3(ROOM_W + t, wall_h, t))
			_box_shape(body, Vector3(rcx, wall_h * 0.5, sz), Vector3(ROOM_W + t, wall_h, t))
		ceil_s.box(Vector3(rcx, wall_h + 0.2, secret_cz), Vector3(ROOM_W + t, 0.4, ROOM_L + t))
		_box_shape(body, Vector3(rcx, wall_h + 0.2, secret_cz), Vector3(ROOM_W + t, 0.4, ROOM_L + t))

	# tall ceiling: the whole hall is roofed at ceil_y, so it reads as one giant
	# chamber, dark, with the player's lantern the only light inside
	ceil_s.box(Vector3(span * 0.5, ceil_y, span * 0.5), Vector3(span + 4.0, 0.8, span + 4.0))
	_box_shape(body, Vector3(span * 0.5, ceil_y, span * 0.5), Vector3(span + 4.0, 0.8, span + 4.0))

	_add_mesh(root, walls.commit(), "MazeWalls")
	_add_mesh(root, floor_s.commit(), "MazeFloor")
	_add_mesh(root, ceil_s.commit(), "MazeCeiling")
	root.position = Vector3(x0, 0, z0)

	# A few standing braziers: four shadowless omni lights is the cheapest way to
	# keep a 64 m stone hall readable in a game that is otherwise pitch black.
	for b in 4:
		var bx: float = (float(b % 2) + 0.5) * span * 0.5 + span * 0.25
		var bz: float = (float(b / 2) + 0.5) * span * 0.5 + span * 0.25
		var torch := OmniLight3D.new()
		torch.position = Vector3(bx, 3.2, bz)
		torch.light_color = Color(1.0, 0.62, 0.28)
		torch.light_energy = 3.2
		torch.omni_range = 16.0
		torch.omni_attenuation = 1.1
		torch.shadow_enabled = false
		root.add_child(torch)
		var flame := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.22
		sm.height = 0.5
		sm.radial_segments = 6
		sm.rings = 3
		var fm := StandardMaterial3D.new()
		fm.albedo_color = Color(1.0, 0.55, 0.2)
		fm.emission_enabled = true
		fm.emission = Color(1.0, 0.45, 0.15)
		fm.emission_energy_multiplier = 3.0
		sm.material = fm
		flame.mesh = sm
		flame.position = Vector3(bx, 3.0, bz)
		root.add_child(flame)

	# A guttering candle in the alcove: without it the secret reads as a black
	# hole once the wall falls, and the chest would be invisible on a phone.
	if secret_r >= 0:
		var candle := OmniLight3D.new()
		candle.position = Vector3(span + ROOM_W - 1.0, 2.4, secret_cz)
		candle.light_color = Color(1.0, 0.68, 0.34)
		candle.light_energy = 2.4
		candle.omni_range = 9.0
		candle.omni_attenuation = 1.2
		candle.shadow_enabled = false
		root.add_child(candle)
		var glow := MeshInstance3D.new()
		var gm := SphereMesh.new()
		gm.radius = 0.16
		gm.height = 0.38
		gm.radial_segments = 6
		gm.rings = 3
		var gmat := StandardMaterial3D.new()
		gmat.albedo_color = Color(1.0, 0.58, 0.22)
		gmat.emission_enabled = true
		gmat.emission = Color(1.0, 0.5, 0.18)
		gmat.emission_energy_multiplier = 3.0
		gm.material = gmat
		glow.mesh = gm
		glow.position = Vector3(span + ROOM_W - 1.0, 2.2, secret_cz)
		root.add_child(glow)

	# cells that are far from the entrance, for skeleton spawns
	var spots: Array = []
	for r in cells:
		for c in cells:
			if Vector2i(c, r).distance_to(Vector2i(0, mid)) < 1.5:
				continue
			spots.append(Vector3(x0 + (float(c) + 0.5) * cell, 0.0, z0 + (float(r) + 0.5) * cell))
	return {
		"root": root,
		"spots": spots,
		"entrance": Vector3(x0 - 1.5, 0.0, z0 + (float(mid) + 0.5) * cell),
		"exit": Vector3(x0 + span + 1.5, 0.0, z0 + (float(mid) + 0.5) * cell),
		"lich": Vector3(x0 + span - cell * 1.5, 0.0, z0 + (float(mid) + 0.5) * cell),
		"secret": {} if secret_r < 0 else {
			"door": Vector3(x0 + span, 0.0, z0 + secret_cz),
			"room": Vector3(x0 + span + ROOM_W * 0.55, 0.0, z0 + secret_cz),
			"open": DOOR_OPEN,
			"height": DOOR_H,
		},
	}

## Medieval town: curtain wall with a gate on the west, a keep, and a grid of
## timber houses. One StaticBody, three merged surfaces.
static func build_city(parent: Node3D, cx: float, cz: float, span: float) -> Dictionary:
	var root := Node3D.new()
	root.name = "Town"
	parent.add_child(root)
	root.position = Vector3(cx, 0, cz)

	var stone := Surf.new(STONE_MAT)
	var homes := Surf.new(HOUSE_MAT)
	var roofs := Surf.new(ROOF_MAT)
	var lit := Surf.new(WINDOW_MAT, 2.2)
	var body := StaticBody3D.new()
	root.add_child(body)

	var half := span * 0.5
	# Solid ground plate for the whole town square, so guards and the player
	# never depend on the streamed terrain being loaded under the city.
	_box_shape(body, Vector3(0, -0.25, 0), Vector3(span + 2.0, 0.5, span + 2.0))
	var wh := 7.0
	var wt := 1.4
	# north / south / east: solid curtain wall
	for sz in [-1.0, 1.0]:
		stone.box(Vector3(0, wh * 0.5, sz * half), Vector3(span, wh, wt))
		_box_shape(body, Vector3(0, wh * 0.5, sz * half), Vector3(span, wh, wt))
	stone.box(Vector3(half, wh * 0.5, 0), Vector3(wt, wh, span))
	_box_shape(body, Vector3(half, wh * 0.5, 0), Vector3(wt, wh, span))
	# west wall, split in two so the gate stays open
	var gate := 7.0
	var seg := (span - gate) * 0.5
	for sz in [-1.0, 1.0]:
		stone.box(Vector3(-half, wh * 0.5, sz * (gate * 0.5 + seg * 0.5)), Vector3(wt, wh, seg))
		_box_shape(body, Vector3(-half, wh * 0.5, sz * (gate * 0.5 + seg * 0.5)), Vector3(wt, wh, seg))
	# gate towers flanking the opening
	for sz in [-1.0, 1.0]:
		stone.box(Vector3(-half, wh * 0.62, sz * (gate * 0.5 + 1.6)), Vector3(3.4, wh * 1.25, 3.2))
		_box_shape(body, Vector3(-half, wh * 0.62, sz * (gate * 0.5 + 1.6)), Vector3(3.4, wh * 1.25, 3.2))

	# keep in the middle of the square
	var kw := 12.0
	stone.box(Vector3(0, 9.0, 0), Vector3(kw, 18.0, kw))
	_box_shape(body, Vector3(0, 9.0, 0), Vector3(kw, 18.0, kw))
	roofs.box(Vector3(0, 19.4, 0), Vector3(kw + 2.0, 1.8, kw + 2.0))

	# houses in four blocks around the keep, deterministic grid with jitter
	var rnd := RandomNumberGenerator.new()
	rnd.seed = 77123
	var houses: Array = []
	for gx in range(-2, 3):
		for gz in range(-2, 3):
			if absi(gx) <= 1 and absi(gz) <= 1:
				continue                      # keep + square
			var px: float = float(gx) * (span * 0.19) + rnd.randf_range(-1.2, 1.2)
			var pz: float = float(gz) * (span * 0.19) + rnd.randf_range(-1.2, 1.2)
			if absf(px) > half - 7.0 or absf(pz) > half - 7.0:
				continue
			var w := rnd.randf_range(5.0, 7.5)
			var d := rnd.randf_range(5.0, 7.5)
			var h := rnd.randf_range(3.4, 5.6)
			homes.box(Vector3(px, h * 0.5, pz), Vector3(w, h, d))
			_box_shape(body, Vector3(px, h * 0.5, pz), Vector3(w, h, d))
			roofs.roof(Vector3(px, h, pz), Vector3(w + 0.8, 0, d + 0.8), 2.2)
			# a warm window pair on the side facing the square
			var fx: float = signf(px) * (w * 0.5 + 0.06)
			lit.box(Vector3(px - fx, h * 0.62, pz), Vector3(0.12, 0.9, 1.0))
			lit.box(Vector3(px - fx, h * 0.62, pz + 1.8), Vector3(0.12, 0.9, 1.0))
			houses.append(Vector3(cx + px, 0.0, cz + pz))

	_add_mesh(root, stone.commit(), "TownStone")
	_add_mesh(root, homes.commit(), "TownHouses")
	_add_mesh(root, roofs.commit(), "TownRoofs")
	_add_mesh(root, lit.commit(), "TownWindows")
	# three lamp posts around the square (no shadows: cheap enough for a phone)
	for i in 3:
		var a := TAU * float(i) / 3.0
		var lx: float = cos(a) * 14.0
		var lz: float = sin(a) * 14.0
		var lamp := OmniLight3D.new()
		lamp.position = Vector3(lx, 4.4, lz)
		lamp.light_color = Color(1.0, 0.74, 0.42)
		lamp.light_energy = 5.0
		lamp.omni_range = 22.0
		lamp.shadow_enabled = false
		root.add_child(lamp)
		var pole := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.12
		cm.bottom_radius = 0.16
		cm.height = 4.2
		cm.radial_segments = 5
		cm.material = StandardMaterial3D.new()
		cm.material.albedo_color = Color(0.12, 0.11, 0.10)
		pole.mesh = cm
		pole.position = Vector3(lx, 2.1, lz)
		root.add_child(pole)
		var head := MeshInstance3D.new()
		var hm := SphereMesh.new()
		hm.radius = 0.3
		hm.height = 0.55
		var _hm_mat := StandardMaterial3D.new()
		_hm_mat.albedo_color = Color(1.0, 0.7, 0.35)
		_hm_mat.emission_enabled = true
		_hm_mat.emission = Color(1.0, 0.6, 0.25)
		_hm_mat.emission_energy_multiplier = 3.0
		hm.material = _hm_mat
		head.mesh = hm
		head.position = Vector3(lx, 4.4, lz)
		root.add_child(head)
	return {"root": root, "houses": houses, "gate": Vector3(cx - half - 2.0, 0.0, cz)}
