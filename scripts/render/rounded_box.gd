class_name RoundedBox
extends RefCounted
## Builds box meshes with rounded edges and corners. Soft edges catch the light,
## which is most of what makes simple shapes read as toys instead of grey boxes.
## Used by tools/make_meshes.gd, which saves the results as resources, so the
## game never builds meshes at run time.


## size: full box size. radius: edge rounding (clamped to fit). segments: steps
## per rounded edge (2–3 is plenty on a phone). UV is the position on the face
## in metres, so a world-scale texture or shader pattern lines up on every part.
static func build(size: Vector3, radius: float, segments: int = 3) -> ArrayMesh:
	var half: Vector3 = size * 0.5
	var r: float = minf(radius, minf(half.x, minf(half.y, half.z)))
	var inner: Vector3 = half - Vector3(r, r, r)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Each face: (normal axis, sign, u axis, v axis) with u × v = normal so the
	# triangles wind the same way on every face.
	var faces: Array = [
		[0, 1.0, 2, 1], [0, -1.0, 1, 2],
		[1, 1.0, 0, 2], [1, -1.0, 2, 0],
		[2, 1.0, 1, 0], [2, -1.0, 0, 1],
	]
	for face: Array in faces:
		_add_face(st, face[0], face[1], face[2], face[3], half, inner, r, segments)
	st.index()
	return st.commit()


static func _steps(h: float, i: float, r: float, segments: int) -> PackedFloat32Array:
	## Coordinates across one face: the rounded strip at each end, flat between.
	var out := PackedFloat32Array()
	if r <= 0.0:
		out.append(-h)
		out.append(h)
		return out
	for k: int in segments + 1:
		out.append(-i - r * cos(PI * 0.5 * float(k) / segments))
	for k: int in segments + 1:
		out.append(i + r * sin(PI * 0.5 * float(k) / segments))
	return out


static func _add_face(st: SurfaceTool, axis: int, sign: float, ua: int, va: int,
		half: Vector3, inner: Vector3, r: float, segments: int) -> void:
	var us: PackedFloat32Array = _steps(half[ua], inner[ua], r, segments)
	var vs: PackedFloat32Array = _steps(half[va], inner[va], r, segments)
	var grid: Array[Vector3] = []
	var normals: Array[Vector3] = []
	for v: float in vs:
		for u: float in us:
			var p := Vector3.ZERO
			p[axis] = half[axis] * sign
			p[ua] = u
			p[va] = v
			var core: Vector3 = p.clamp(-inner, inner)
			var dir: Vector3 = p - core
			var n: Vector3
			if dir.length_squared() < 1e-12:
				n = Vector3.ZERO
				n[axis] = sign
			else:
				n = dir.normalized()
			grid.append(core + n * r if r > 0.0 else p)
			normals.append(n)
	var cols: int = us.size()
	var rows: int = vs.size()
	# Winding: Godot treats clockwise (seen from outside) as front-facing.
	for y: int in rows - 1:
		for x: int in cols - 1:
			var a: int = y * cols + x
			var quad: Array[int] = [a, a + 1, a + cols + 1, a + cols]
			# Skip quads that collapsed to nothing at the corners.
			if grid[quad[0]].is_equal_approx(grid[quad[1]]) and grid[quad[3]].is_equal_approx(grid[quad[2]]):
				continue
			if grid[quad[0]].is_equal_approx(grid[quad[3]]) and grid[quad[1]].is_equal_approx(grid[quad[2]]):
				continue
			var tri_order: Array[int] = [0, 1, 2, 0, 2, 3]
			# Check the winding against the surface normal (diagonals are never degenerate).
			var across: Vector3 = (grid[quad[2]] - grid[quad[0]]).cross(grid[quad[3]] - grid[quad[1]])
			if across.dot(normals[quad[0]] + normals[quad[2]]) > 0.0:
				tri_order = [0, 2, 1, 0, 3, 2]
			for t: int in tri_order:
				var idx: int = quad[t]
				st.set_normal(normals[idx])
				var pos: Vector3 = grid[idx]
				st.set_uv(Vector2(pos[ua], pos[va]))
				st.add_vertex(pos)
