extends SceneTree
## Writes the island's decorations (WB-032) as a few merged meshes, so dozens of
## trees, rocks and flowers cost one draw call (plus its shadow):
## - resources/meshes/world_decor.res: trees, bushes, rocks, flowers, grass tufts
##   and a stepping-stone path round the edge of the island.
## - resources/meshes/world_decor_small.res: flowers, grass tufts and stepping
##   stones (no shadows: too small to need them).
## - resources/meshes/world_far.res: small islands on the horizon.
## - resources/meshes/world_clouds.res: clouds (their own node, so they can drift).
## - resources/meshes/world_gull.res: one seagull (nose towards -Z, wings flap in
##   shaders/toy_bird.gdshader); the scene has four circling the island.
## - resources/meshes/goal_flag.res: the chequered goal flag.
## - scenes/world/island_decor.tscn: both island meshes, plus simple collision for
##   trees, bushes and big rocks (so nothing walks or builds through them).
## Run from the repository root:
##   godot --headless --path . -s res://tools/make_decor.gd
## Everything is made from Godot's primitive meshes with a fixed random seed, so
## the output is the same every run and there are no third-party assets.
##
## Layout rules (keep them when adding things):
## - Trees, bushes and big rocks stand more than 18.5 m from the island centre:
##   visitors walk in from 18 m (VisitorService.EDGE_DISTANCE) and never meet them.
## - Nothing on challenge ground, the delivery lane, the banks or the ramp.
## - Flat stones and flowers have no collision and sit almost flush with the
##   ground, so a part placed on top simply hides them.

const MATERIAL_PATH := "res://resources/materials/toy_decor.tres"
const SHADER_PATH := "res://shaders/toy_decor.gdshader"
const BIRD_SHADER_PATH := "res://shaders/toy_bird.gdshader"
const BIRD_MATERIAL_PATH := "res://resources/materials/toy_bird.tres"
const MESH_DIR := "res://resources/meshes/"
const SCENE_PATH := "res://scenes/world/island_decor.tscn"
const WORLD_LAYER: int = 1

## Colours (sRGB, as picked); stored linear in the mesh.
const LEAF: Array[Color] = [Color(0.36, 0.70, 0.34), Color(0.30, 0.62, 0.36), Color(0.46, 0.76, 0.32)]
const PINE: Array[Color] = [Color(0.20, 0.52, 0.40), Color(0.24, 0.58, 0.42)]
const TRUNK := Color(0.55, 0.38, 0.26)
const ROCK: Array[Color] = [Color(0.66, 0.66, 0.70), Color(0.58, 0.60, 0.66), Color(0.72, 0.70, 0.68)]
const STONE := Color(0.84, 0.80, 0.72)
const PETALS: Array[Color] = [Color(0.98, 0.62, 0.72), Color(0.99, 0.84, 0.30), Color(0.97, 0.97, 0.95), Color(0.70, 0.58, 0.95)]
const STEM := Color(0.34, 0.62, 0.30)
const TUFT: Array[Color] = [Color(0.40, 0.72, 0.32), Color(0.50, 0.78, 0.36)]
const SAND := Color(0.93, 0.85, 0.64)
const CLOUD := Color(0.99, 0.99, 1.0)
## Far things blend this much towards the horizon colour, so they read as distant.
const HAZE := Color(0.74, 0.86, 0.96)
const FAR_HAZE: float = 0.35
## Clouds go once round the island in this many seconds (about 0.3 degrees a second).
const CLOUD_DRIFT_SECONDS: float = 1200.0
## Gulls: [orbit radius m, height m, seconds per lap, wing-beat phase, start angle].
## They circle just outside the island, low enough to sit in the band of sky the
## camera shows above the horizon.
const GULLS: Array = [[26.0, 7.0, 70.0, 0.0, 0.0], [32.0, 10.0, 95.0, 2.1, 2.2],
	[24.0, 12.0, 85.0, 4.0, 3.9], [36.0, 8.0, 110.0, 1.2, 5.3]]
const GULL_SCALE: float = 1.25

## Ground heights: island top, bank tops, beach top.
const GROUND_Y: float = 0.0
const BANK_Y: float = 2.0
const BEACH_Y: float = -0.35

## [x, z, kind, height]. kind: round or pine.
const TREES: Array = [
	# North tree line behind the banks (what you see from the start).
	[-18.5, -18.0, "round", 3.2], [-16.2, -18.9, "pine", 3.8], [-13.4, -17.9, "round", 2.8],
	[-10.6, -18.9, "pine", 3.2], [-8.4, -18.0, "round", 2.6],
	[7.6, -18.6, "round", 2.7], [10.2, -17.6, "pine", 3.5], [13.1, -18.8, "round", 3.1],
	[16.0, -17.3, "pine", 3.9], [18.9, -18.9, "round", 2.6],
	# West, south and east edges.
	[-18.8, -11.5, "pine", 3.3], [-19.0, 10.5, "round", 2.6], [-6.5, 19.0, "round", 2.9],
	[5.5, 19.2, "pine", 3.3], [18.9, 18.9, "round", 2.5], [19.0, -5.0, "pine", 3.1],
	[19.2, 7.6, "round", 2.4],
]
## [x, z, size]
const BUSHES: Array = [
	[-17.2, -16.4, 1.0], [-12.0, -19.3, 0.8], [9.0, -19.3, 0.9], [14.7, -16.9, 0.8],
	[-19.2, -13.6, 0.7], [-19.3, 13.0, 0.9], [-3.8, 19.3, 0.8], [3.2, 19.4, 0.7],
	[19.3, -7.6, 0.8], [17.0, 19.2, 0.9],
]
## [x, y, z, size, solid]
const ROCKS: Array = [
	[-19.3, GROUND_Y, -15.2, 0.8, true], [17.6, GROUND_Y, -19.3, 0.7, true],
	[19.4, GROUND_Y, -9.6, 0.6, true], [-19.4, GROUND_Y, 8.3, 0.6, true],
	[-8.8, GROUND_Y, 19.4, 0.7, true],
	# On the beach (small, no collision).
	[-21.0, BEACH_Y, -4.0, 0.45, false], [-20.8, BEACH_Y, -3.2, 0.3, false],
	[21.0, BEACH_Y, 2.0, 0.5, false], [3.0, BEACH_Y, 21.2, 0.4, false],
	[-14.0, BEACH_Y, -21.1, 0.5, false], [-13.3, BEACH_Y, -21.3, 0.3, false],
	[12.0, BEACH_Y, -21.1, 0.35, false], [21.2, BEACH_Y, -15.0, 0.45, false],
	[-21.2, BEACH_Y, 17.0, 0.4, false], [16.0, BEACH_Y, 21.2, 0.35, false],
]
## Areas kept free of flowers and grass: [x_min, z_min, x_max, z_max].
const KEEP_CLEAR: Array = [
	[8.4, -0.5, 15.6, 18.6],    # delivery lane and goal
	[0.0, 9.5, 20.0, 16.5],     # long crossing ground and river
	[10.5, 8.5, 17.5, 15.5],    # lookout
	[-15.3, -13.3, -2.7, -2.7], # west bank
	[2.7, -13.3, 15.3, -2.7],   # east bank
	[-11.3, -3.0, -6.7, 5.6],   # west ramp
	[-7.0, -19.5, 5.6, -17.0],  # waterway dock and reeds
	[-19.6, -6.5, -16.8, 6.5],  # festival park poles
]

var _rng := RandomNumberGenerator.new()


class MeshBuilder:
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()

	## Adds a primitive mesh, moved by xf, in one colour. sway: how much the top of
	## the piece moves in the wind (the bottom stays put).
	func add(mesh: PrimitiveMesh, xf: Transform3D, color: Color, sway: float = 0.0) -> void:
		var arrays: Array = mesh.get_mesh_arrays()
		var src_verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var src_normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		var src_indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		var low: float = INF
		var high: float = -INF
		for v: Vector3 in src_verts:
			low = minf(low, v.y)
			high = maxf(high, v.y)
		var normal_basis: Basis = xf.basis.inverse().transposed()
		var base: int = verts.size()
		var linear: Color = color.srgb_to_linear()
		for i: int in src_verts.size():
			verts.append(xf * src_verts[i])
			normals.append((normal_basis * src_normals[i]).normalized())
			var t: float = (src_verts[i].y - low) / maxf(high - low, 0.001)
			colors.append(Color(linear.r, linear.g, linear.b, 1.0 - sway * t))
		for index: int in src_indices:
			indices.append(base + index)

	func commit(material: Material) -> ArrayMesh:
		var arrays: Array = []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = verts
		arrays[Mesh.ARRAY_NORMAL] = normals
		arrays[Mesh.ARRAY_COLOR] = colors
		arrays[Mesh.ARRAY_INDEX] = indices
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		mesh.surface_set_material(0, material)
		return mesh


func _initialize() -> void:
	_rng.seed = 2032
	var material := ShaderMaterial.new()
	material.shader = load(SHADER_PATH)
	_save(material, MATERIAL_PATH)
	material = load(MATERIAL_PATH)

	var bodies: Array = []  # [position, radius, height]
	var near := MeshBuilder.new()
	for tree: Array in TREES:
		var at := Vector3(tree[0], GROUND_Y, tree[1])
		if tree[2] == "pine":
			_pine(near, at, tree[3])
		else:
			_round_tree(near, at, tree[3])
		bodies.append([at, 0.35, tree[3]])
	for bush: Array in BUSHES:
		var at := Vector3(bush[0], GROUND_Y, bush[1])
		_bush(near, at, bush[2])
		bodies.append([at, 0.6 * bush[2], 0.9 * bush[2]])
	for rock: Array in ROCKS:
		var at := Vector3(rock[0], rock[1], rock[2])
		_rock(near, at, rock[3])
		if rock[4]:
			bodies.append([at, 0.8 * rock[3], 0.7 * rock[3]])
	# Flowers, grass and flat stones are tiny: their own mesh, which casts no shadow.
	var small := MeshBuilder.new()
	_path(small)
	_scatter(small, bodies)
	_save(near.commit(material), MESH_DIR + "world_decor.res")
	_save(small.commit(material), MESH_DIR + "world_decor_small.res")

	var far := MeshBuilder.new()
	_far_islands(far)
	var far_mesh: ArrayMesh = far.commit(material)
	_save(far_mesh, MESH_DIR + "world_far.res")
	var clouds := MeshBuilder.new()
	_clouds(clouds)
	_save(clouds.commit(material), MESH_DIR + "world_clouds.res")
	var bird_material := ShaderMaterial.new()
	bird_material.shader = load(BIRD_SHADER_PATH)
	_save(bird_material, BIRD_MATERIAL_PATH)
	bird_material = load(BIRD_MATERIAL_PATH)
	var gull := MeshBuilder.new()
	_gull(gull)
	_save(gull.commit(bird_material), MESH_DIR + "world_gull.res")

	var flag := MeshBuilder.new()
	_goal_flag(flag)
	_save(flag.commit(material), MESH_DIR + "goal_flag.res")

	_save_scene(load(MESH_DIR + "world_decor.res"), load(MESH_DIR + "world_decor_small.res"),
		load(MESH_DIR + "world_far.res"), load(MESH_DIR + "world_clouds.res"), load(MESH_DIR + "world_gull.res"),
		bird_material, bodies)
	print("decor triangles: %d near, %d small, %d far; %d bodies" % [near.indices.size() / 3,
		small.indices.size() / 3, far.indices.size() / 3, bodies.size()])
	quit()


# --- Pieces ---------------------------------------------------------------------

func _sphere(radius: float, radial: int = 10, rings: int = 6) -> SphereMesh:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = radial
	mesh.rings = rings
	return mesh


## The bottom cap is left off: every cylinder here stands on something that hides it.
func _cylinder(top: float, bottom: float, height: float, radial: int = 8) -> CylinderMesh:
	var mesh := CylinderMesh.new()
	mesh.cap_bottom = false
	mesh.cap_top = top > 0.0
	mesh.top_radius = top
	mesh.bottom_radius = bottom
	mesh.height = height
	mesh.radial_segments = radial
	mesh.rings = 0
	return mesh


func _pick(colors: Array[Color]) -> Color:
	var c: Color = colors[_rng.randi() % colors.size()]
	return c.lightened(_rng.randf_range(-0.04, 0.06))


func _turn() -> Basis:
	return Basis(Vector3.UP, _rng.randf() * TAU)


func _round_tree(mb: MeshBuilder, at: Vector3, h: float) -> void:
	var trunk_h: float = h * 0.5
	mb.add(_cylinder(0.14, 0.2, trunk_h), Transform3D(Basis.IDENTITY, at + Vector3(0, trunk_h * 0.5, 0)), TRUNK)
	var r: float = h * 0.3
	var leaf: Color = _pick(LEAF)
	var turn: Basis = _turn()
	mb.add(_sphere(r), Transform3D(Basis.IDENTITY, at + Vector3(0, h - r, 0)), leaf, 1.0)
	mb.add(_sphere(r * 0.72), Transform3D(Basis.IDENTITY, at + turn * Vector3(r * 0.8, h - r * 1.45, 0)), leaf.darkened(0.06), 1.0)
	mb.add(_sphere(r * 0.62), Transform3D(Basis.IDENTITY, at + turn * Vector3(-r * 0.6, h - r * 1.5, r * 0.5)), leaf.lightened(0.05), 1.0)


func _pine(mb: MeshBuilder, at: Vector3, h: float) -> void:
	mb.add(_cylinder(0.12, 0.16, h * 0.3), Transform3D(Basis.IDENTITY, at + Vector3(0, h * 0.15, 0)), TRUNK)
	var color: Color = _pick(PINE)
	var levels: int = 3
	for i: int in levels:
		var width: float = h * (0.34 - i * 0.08)
		var tier_h: float = h * 0.38
		var y: float = h * (0.22 + i * 0.22) + tier_h * 0.5
		mb.add(_cylinder(0.0, width, tier_h, 9), Transform3D(_turn(), at + Vector3(0, y, 0)),
			color.lightened(i * 0.05), 0.6 + i * 0.2)


func _bush(mb: MeshBuilder, at: Vector3, s: float) -> void:
	var color: Color = _pick(LEAF).darkened(0.08)
	var squash := Basis.from_scale(Vector3(1, 0.8, 1))
	var turn: Basis = _turn()
	for offset: Vector3 in [Vector3(0, 0.42, 0), Vector3(0.42, 0.3, 0.1), Vector3(-0.35, 0.28, 0.25)]:
		var r: float = s * (0.5 if offset.x == 0.0 else 0.38)
		mb.add(_sphere(r, 9, 5), Transform3D(squash, at + turn * (offset * s)), color.lightened(_rng.randf() * 0.06), 0.5)


func _rock(mb: MeshBuilder, at: Vector3, s: float) -> void:
	# Few segments on purpose: the flat facets read as stone.
	var shape := Basis.from_scale(Vector3(s, s * 0.62, s * 0.82))
	mb.add(_sphere(1.0, 7, 4), Transform3D(_turn() * shape, at + Vector3(0, s * 0.18, 0)), _pick(ROCK))


func _flower(mb: MeshBuilder, at: Vector3) -> void:
	var h: float = _rng.randf_range(0.26, 0.4)
	mb.add(_cylinder(0.015, 0.02, h, 4), Transform3D(Basis.IDENTITY, at + Vector3(0, h * 0.5, 0)), STEM, 0.5)
	mb.add(_sphere(0.1, 5, 2), Transform3D(Basis.from_scale(Vector3(1, 0.6, 1)), at + Vector3(0, h, 0)), _pick(PETALS), 1.0)


func _tuft(mb: MeshBuilder, at: Vector3) -> void:
	var color: Color = _pick(TUFT)
	var turn: Basis = _turn()
	for k: int in 3:
		var tilt := Basis(turn * Vector3.RIGHT.rotated(Vector3.UP, k * TAU / 3.0), deg_to_rad(18.0))
		var h: float = _rng.randf_range(0.3, 0.48)
		mb.add(_cylinder(0.0, 0.06, h, 4), Transform3D(tilt, at + Vector3(0, h * 0.45, 0)), color, 1.0)


func _stone(mb: MeshBuilder, at: Vector3) -> void:
	var r: float = _rng.randf_range(0.28, 0.4)
	var shape := Basis.from_scale(Vector3(1.0, 1.0, _rng.randf_range(0.75, 1.0)))
	mb.add(_cylinder(r, r, 0.06, 8), Transform3D(_turn() * shape, at), STONE.lightened(_rng.randf() * 0.05))


# --- Layout ---------------------------------------------------------------------

## Stepping stones from the start towards the gap, and from the start down to the beach.
func _path(mb: MeshBuilder) -> void:
	for i: int in 8:
		var z: float = 6.6 - i * 1.15
		_stone(mb, Vector3(_rng.randf_range(-0.25, 0.25), GROUND_Y, z))
	for i: int in 9:
		var z: float = 9.6 + i * 1.15
		_stone(mb, Vector3(sin(z * 0.5) * 0.6, GROUND_Y, z))


## Flowers and grass tufts in small patches: many round the edge of the island,
## a few out in the open (low enough that a part placed there covers them), and
## a line along the back edge of each bank. Patches read better than a thin
## even sprinkle, and leave open ground to build on.
func _scatter(mb: MeshBuilder, bodies: Array) -> void:
	var patches: int = 0
	var tries: int = 0
	while patches < 44 and tries < 5000:
		tries += 1
		var centre := Vector3(_rng.randf_range(-19.2, 19.2), GROUND_Y, _rng.randf_range(-19.2, 19.2))
		var edge: bool = maxf(absf(centre.x), absf(centre.z)) > 15.5
		if not edge and (patches % 4 != 0 or centre.length() < 6.0):
			continue  # one patch in four may sit in the open, never near the start
		if not _is_clear(centre, bodies):
			continue
		var flowers: bool = _rng.randf() < 0.45
		var count: int = _rng.randi_range(5, 9)
		for k: int in count:
			var p: Vector3 = centre + Vector3(_rng.randf_range(-0.9, 0.9), 0, _rng.randf_range(-0.9, 0.9))
			if absf(p.x) > 19.7 or absf(p.z) > 19.7 or not _is_clear(p, bodies):
				continue
			if flowers and k % 3 != 2:
				_flower(mb, p)
			else:
				_tuft(mb, p)
		patches += 1
	for bank_x: float in [-9.0, 9.0]:
		for i: int in 14:
			var p := Vector3(bank_x + _rng.randf_range(-5.6, 5.6), BANK_Y, _rng.randf_range(-12.75, -12.35))
			if i % 3 == 0:
				_flower(mb, p)
			else:
				_tuft(mb, p)


func _is_clear(p: Vector3, bodies: Array) -> bool:
	for area: Array in KEEP_CLEAR:
		if p.x > area[0] and p.x < area[2] and p.z > area[1] and p.z < area[3]:
			return false
	for body: Array in bodies:
		var at: Vector3 = body[0]
		if Vector2(p.x - at.x, p.z - at.z).length() < body[1] + 0.3:
			return false
	if absf(p.x) < 1.2 and p.z > 5.5:
		return false  # the stepping-stone path
	return true


func _far_islands(mb: MeshBuilder) -> void:
	# [x, z, radius, trees]: far enough that you can never reach them, spread round
	# the horizon so every view has something on it.
	var islands: Array = [[-150, -190, 26, 5], [120, -230, 34, 7], [230, -40, 22, 4],
		[200, 150, 28, 5], [-60, 240, 24, 4], [-230, 60, 30, 6]]
	for island: Array in islands:
		var at := Vector3(island[0], -0.6, island[1])
		var r: float = island[2]
		mb.add(_sphere(1.0, 14, 6), Transform3D(Basis.from_scale(Vector3(r, r * 0.12, r * 0.85)), at),
			_far(SAND))
		mb.add(_sphere(1.0, 14, 6), Transform3D(Basis.from_scale(Vector3(r * 0.78, r * 0.3, r * 0.62)),
			at + Vector3(0, r * 0.04, 0)), _far(LEAF[0]))
		for t: int in island[3]:
			var angle: float = _rng.randf() * TAU
			var d: float = _rng.randf_range(0.1, 0.55) * r
			var spot: Vector3 = at + Vector3(cos(angle) * d, r * 0.22, sin(angle) * d * 0.8)
			var h: float = _rng.randf_range(7.0, 11.0)
			mb.add(_cylinder(0.0, h * 0.32, h, 7), Transform3D(Basis.IDENTITY, spot + Vector3(0, h * 0.5, 0)),
				_far(_pick(PINE)))


func _clouds(mb: MeshBuilder) -> void:
	for i: int in 14:
		var angle: float = i * TAU / 14.0 + _rng.randf_range(-0.15, 0.15)
		var d: float = _rng.randf_range(110.0, 210.0)
		var at := Vector3(cos(angle) * d, _rng.randf_range(38.0, 60.0), sin(angle) * d)
		var size: float = _rng.randf_range(5.0, 9.0)
		var flat := Basis.from_scale(Vector3(1.0, 0.62, 1.0))
		var puffs: int = _rng.randi_range(4, 6)
		var across: Vector3 = Vector3(-sin(angle), 0, cos(angle))
		for p: int in puffs:
			var along: float = (p - (puffs - 1) * 0.5) * size * 0.75
			var r: float = size * _rng.randf_range(0.6, 1.0) * (1.0 - absf(along) / (size * puffs) * 0.8)
			var spot: Vector3 = at + across * along + Vector3(0, r * 0.25, _rng.randf_range(-1.0, 1.0) * size * 0.3)
			mb.add(_sphere(r, 10, 5), Transform3D(flat, spot), CLOUD.lerp(HAZE, 0.12))


## A seagull, nose towards -Z, wings out along X (they flap in toy_bird.gdshader,
## which moves vertices by how far they are from the body). About 3 m across once
## scaled, big for a gull, so it reads from the island.
func _gull(mb: MeshBuilder) -> void:
	var white := Color(0.97, 0.97, 0.96)
	var grey := Color(0.72, 0.75, 0.80)
	var tip := Color(0.22, 0.25, 0.32)
	mb.add(_sphere(0.2, 8, 4), Transform3D(Basis.from_scale(Vector3(0.85, 0.8, 1.9)), Vector3.ZERO), white)
	mb.add(_sphere(0.13, 8, 4), Transform3D(Basis.IDENTITY, Vector3(0, 0.07, -0.42)), white)
	var beak := _cylinder(0.0, 0.045, 0.2, 6)
	mb.add(beak, Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0, 0.05, -0.62)), Color(1.0, 0.62, 0.15))
	mb.add(_box(Vector3(0.3, 0.03, 0.26), 1), Transform3D(Basis.IDENTITY, Vector3(0, 0.0, 0.42)), white)
	for side: float in [-1.0, 1.0]:
		mb.add(_box(Vector3(0.62, 0.035, 0.36), 4), Transform3D(Basis.IDENTITY, Vector3(side * 0.43, 0.04, 0.0)), grey)
		mb.add(_box(Vector3(0.5, 0.03, 0.3), 3), Transform3D(Basis.IDENTITY, Vector3(side * 1.0, 0.04, 0.03)), grey)
		mb.add(_box(Vector3(0.18, 0.025, 0.24), 1), Transform3D(Basis.IDENTITY, Vector3(side * 1.34, 0.04, 0.05)), tip)


func _box(size: Vector3, subdivisions_x: int) -> BoxMesh:
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh.subdivide_width = subdivisions_x
	return mesh


func _far(color: Color) -> Color:
	return color.lerp(HAZE, FAR_HAZE)


## Pole with a yellow ball on top, a round stone foot, and a chequered banner
## pointing along +Z that waves (its free end moves most).
func _goal_flag(mb: MeshBuilder) -> void:
	mb.add(_cylinder(0.32, 0.4, 0.14, 12), Transform3D(Basis.IDENTITY, Vector3(0, 0.07, 0)), ROCK[0])
	mb.add(_cylinder(0.05, 0.06, 2.6, 8), Transform3D(Basis.IDENTITY, Vector3(0, 1.3, 0)), Color(0.97, 0.96, 0.92))
	mb.add(_sphere(0.12, 10, 5), Transform3D(Basis.IDENTITY, Vector3(0, 2.66, 0)), Color(1.0, 0.80, 0.24))
	var cell: float = 0.15
	for row: int in 4:
		for column: int in 6:
			var box := BoxMesh.new()
			box.size = Vector3(0.03, cell, cell)
			var color: Color = Color(1.0, 0.80, 0.24) if (row + column) % 2 == 0 else Color(0.13, 0.17, 0.29)
			var free_end: float = (column + 1) / 6.0
			var at := Vector3(0, 1.95 + (row + 0.5) * cell, 0.06 + (column + 0.5) * cell)
			_add_flat(mb, box, Transform3D(Basis.IDENTITY, at), color, free_end)


## Like MeshBuilder.add, but every vertex gets the same sway weight.
func _add_flat(mb: MeshBuilder, mesh: PrimitiveMesh, xf: Transform3D, color: Color, sway: float) -> void:
	var start: int = mb.colors.size()
	mb.add(mesh, xf, color, 0.0)
	for i: int in range(start, mb.colors.size()):
		var c: Color = mb.colors[i]
		c.a = 1.0 - sway
		mb.colors[i] = c


# --- Output ---------------------------------------------------------------------

func _save_scene(near_mesh: Mesh, small_mesh: Mesh, far_mesh: Mesh, clouds_mesh: Mesh, gull_mesh: Mesh,
		bird_material: ShaderMaterial, bodies: Array) -> void:
	var root := Node3D.new()
	root.name = "IslandDecor"
	var near := MeshInstance3D.new()
	near.name = "Near"
	near.mesh = near_mesh
	root.add_child(near)
	near.owner = root
	var small := MeshInstance3D.new()
	small.name = "Small"
	small.mesh = small_mesh
	small.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(small)
	small.owner = root
	var far := MeshInstance3D.new()
	far.name = "Far"
	far.mesh = far_mesh
	far.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(far)
	far.owner = root
	var clouds := MeshInstance3D.new()
	clouds.name = "Clouds"
	clouds.mesh = clouds_mesh
	clouds.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	clouds.set_meta(&"drift_seconds", CLOUD_DRIFT_SECONDS)  # one slow turn round the island
	root.add_child(clouds)
	clouds.owner = root
	# Gulls: each is a pivot at the island's centre that turns slowly, with the bird out at its radius.
	var gulls := Node3D.new()
	gulls.name = "Gulls"
	root.add_child(gulls)
	gulls.owner = root
	for i: int in GULLS.size():
		var spec: Array = GULLS[i]  # [radius, height, seconds per lap, wing beat phase, start angle]
		var orbit := Node3D.new()
		orbit.name = "Orbit%d" % i
		orbit.rotation.y = spec[4]
		orbit.set_meta(&"drift_seconds", spec[2])
		gulls.add_child(orbit)
		orbit.owner = root
		var bird := MeshInstance3D.new()
		bird.name = "Gull"
		bird.mesh = gull_mesh
		bird.position = Vector3(spec[0], spec[1], 0)
		bird.rotation.z = deg_to_rad(10.0)  # leans into the turn
		bird.scale = Vector3.ONE * GULL_SCALE
		bird.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var own: ShaderMaterial = bird_material.duplicate()
		own.set_shader_parameter(&"phase", spec[3])
		bird.material_override = own
		orbit.add_child(bird)
		bird.owner = root
	var body := StaticBody3D.new()
	body.name = "Bodies"
	body.collision_layer = WORLD_LAYER
	body.collision_mask = 0
	root.add_child(body)
	body.owner = root
	for i: int in bodies.size():
		var spec: Array = bodies[i]
		var shape := CylinderShape3D.new()
		shape.radius = spec[1]
		shape.height = spec[2]
		var collision := CollisionShape3D.new()
		collision.name = "Shape%d" % i
		collision.shape = shape
		collision.position = (spec[0] as Vector3) + Vector3(0, spec[2] * 0.5, 0)
		body.add_child(collision)
		collision.owner = root
	var packed := PackedScene.new()
	packed.pack(root)
	_save(packed, SCENE_PATH)
	root.free()


func _save(resource: Resource, path: String) -> void:
	var err: Error = ResourceSaver.save(resource, path)
	if err != OK:
		push_error("could not save %s (%s)" % [path, error_string(err)])
	else:
		print("saved ", path)
