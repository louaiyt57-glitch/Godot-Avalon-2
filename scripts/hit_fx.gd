extends Node3D
## Combat effects: crescent slash arcs, thrust streaks, spell rings and sparks.
##
## Everything is pooled and built once. A swing costs one visible flag, one
## scale tween and no allocation, which is what keeps combat smooth on a phone.

const ARC_SEGMENTS := 10
const ARC_INNER := 0.45
const ARC_OUTER := 1.15
const ARC_SPREAD := 1.15          ## radians of the crescent
const SPARK_COUNT := 10

var _arcs: Array[MeshInstance3D] = []
var _sparks: Array[MeshInstance3D] = []
var _rings: Array[MeshInstance3D] = []
var _streaks: Array[MeshInstance3D] = []
var _spark_mesh: SphereMesh
var _ring_mesh: TorusMesh
var _streak_mesh: BoxMesh

func _ready() -> void:
	_spark_mesh = SphereMesh.new()
	_spark_mesh.radius = 0.06
	_spark_mesh.height = 0.12
	_ring_mesh = TorusMesh.new()
	_ring_mesh.inner_radius = 0.55
	_ring_mesh.outer_radius = 0.7
	_streak_mesh = BoxMesh.new()
	_streak_mesh.size = Vector3(0.08, 0.08, 1.4)
	prewarm()

## Build one of each effect up front so no swing compiles a shader.
func prewarm() -> void:
	for i in 3:
		_arcs.append(_make_arc())
	for i in 4:
		_rings.append(_make_ring())
	for i in 4:
		_streaks.append(_make_streak())
	for i in SPARK_COUNT * 2:
		_sparks.append(_make_spark())

func _mat(color: Color, additive: bool) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD if additive else BaseMaterial3D.BLEND_MODE_MIX
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.disable_receive_shadows = true
	m.albedo_color = color
	m.emission_enabled = true
	m.emission = Color(color.r, color.g, color.b)
	m.emission_energy_multiplier = 2.0
	return m

## Crescent in the XY plane: reads as a sword sweep once tilted to the swing.
func _arc_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := ARC_SEGMENTS
	for i in n:
		var a0 := -ARC_SPREAD * 0.5 + ARC_SPREAD * float(i) / float(n)
		var a1 := -ARC_SPREAD * 0.5 + ARC_SPREAD * float(i + 1) / float(n)
		var thin0 := 1.0 - absf(float(i) / float(n) - 0.5) * 1.2
		var thin1 := 1.0 - absf(float(i + 1) / float(n) - 0.5) * 1.2
		var inner0 := ARC_OUTER - (ARC_OUTER - ARC_INNER) * maxf(0.15, thin0)
		var inner1 := ARC_OUTER - (ARC_OUTER - ARC_INNER) * maxf(0.15, thin1)
		var o0 := Vector3(cos(a0) * ARC_OUTER, sin(a0) * ARC_OUTER, 0)
		var o1 := Vector3(cos(a1) * ARC_OUTER, sin(a1) * ARC_OUTER, 0)
		var i0 := Vector3(cos(a0) * inner0, sin(a0) * inner0, 0)
		var i1 := Vector3(cos(a1) * inner1, sin(a1) * inner1, 0)
		_quad(st, i0, o0, o1, i1)
	return st.commit()

func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	for v in [a, b, c, a, c, d]:
		st.add_vertex(v)

func _make_arc() -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = _arc_mesh()
	mi.material_override = _mat(Color(1, 1, 1, 0.75), true)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visible = false
	add_child(mi)
	return mi

func _make_ring() -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = _ring_mesh
	mi.material_override = _mat(Color(1, 1, 1, 0.8), true)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visible = false
	add_child(mi)
	return mi

func _make_streak() -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = _streak_mesh
	mi.material_override = _mat(Color(1, 1, 1, 0.7), true)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visible = false
	add_child(mi)
	return mi

func _make_spark() -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = _spark_mesh
	mi.material_override = _mat(Color(1, 1, 1, 0.9), true)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visible = false
	add_child(mi)
	return mi

func _take(pool: Array) -> MeshInstance3D:
	for m in pool:
		if not m.visible:
			return m
	var extra: MeshInstance3D
	if pool == _arcs:
		extra = _make_arc()
	elif pool == _rings:
		extra = _make_ring()
	elif pool == _streaks:
		extra = _make_streak()
	else:
		extra = _make_spark()
	pool.append(extra)
	return extra

## Sword / axe sweep: a crescent that grows out of the weapon and fades.
func slash(pos: Vector3, yaw: float, color: Color, big := false, tilt := 70.0) -> void:
	var mi := _take(_arcs)
	var m := mi.material_override as StandardMaterial3D
	m.albedo_color = Color(color.r, color.g, color.b, 0.85)
	m.emission = color
	mi.visible = true
	mi.transparency = 0.0
	mi.scale = Vector3.ONE * (0.55 if big else 0.4)
	mi.global_position = pos
	mi.rotation = Vector3(deg_to_rad(tilt), yaw, 0.0)
	var tw := mi.create_tween()
	tw.set_parallel(true)
	tw.tween_property(mi, "scale", Vector3.ONE * (1.5 if big else 1.05), 0.2)
	tw.tween_property(mi, "transparency", 1.0, 0.2)
	tw.chain().tween_callback(func() -> void: mi.visible = false)

## Spear / thrust: a short bright streak along the strike direction.
func thrust(pos: Vector3, yaw: float, color: Color) -> void:
	var mi := _take(_streaks)
	var m := mi.material_override as StandardMaterial3D
	m.albedo_color = Color(color.r, color.g, color.b, 0.9)
	m.emission = color
	mi.visible = true
	mi.transparency = 0.0
	mi.scale = Vector3(0.7, 0.7, 0.6)
	mi.global_position = pos
	mi.rotation = Vector3(0, yaw, 0)
	var tw := mi.create_tween()
	tw.set_parallel(true)
	tw.tween_property(mi, "scale", Vector3(0.35, 0.35, 2.4), 0.16)
	tw.tween_property(mi, "transparency", 1.0, 0.16)
	tw.chain().tween_callback(func() -> void: mi.visible = false)

## Magic: an expanding ring plus sparks, so a cast reads even at a distance.
func cast(pos: Vector3, color: Color, big := true) -> void:
	var mi := _take(_rings)
	var m := mi.material_override as StandardMaterial3D
	m.albedo_color = Color(color.r, color.g, color.b, 0.9)
	m.emission = color
	mi.visible = true
	mi.transparency = 0.0
	mi.scale = Vector3.ONE * 0.35
	mi.global_position = pos
	mi.rotation = Vector3(deg_to_rad(70), 0, 0)
	var tw := mi.create_tween()
	tw.set_parallel(true)
	tw.tween_property(mi, "scale", Vector3.ONE * (3.4 if big else 1.8), 0.32)
	tw.tween_property(mi, "transparency", 1.0, 0.32)
	tw.chain().tween_callback(func() -> void: mi.visible = false)
	sparks(pos, color, 8)

## Impact: a handful of sparks thrown out of the hit point.
func sparks(pos: Vector3, color: Color, count := 6) -> void:
	for i in count:
		var mi := _take(_sparks)
		var m := mi.material_override as StandardMaterial3D
		m.albedo_color = Color(color.r, color.g, color.b, 1.0)
		m.emission = color
		mi.visible = true
		mi.transparency = 0.0
		mi.scale = Vector3.ONE * randf_range(0.8, 1.8)
		mi.global_position = pos
		var dir := Vector3(randf_range(-1, 1), randf_range(0.2, 1.4), randf_range(-1, 1)).normalized()
		var tw := mi.create_tween()
		tw.set_parallel(true)
		tw.tween_property(mi, "global_position", pos + dir * randf_range(0.5, 1.4), 0.28)
		tw.tween_property(mi, "transparency", 1.0, 0.28)
		tw.chain().tween_callback(func() -> void: mi.visible = false)
