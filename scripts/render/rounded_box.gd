class_name RoundedBox
extends RefCounted
## Builds box and wedge meshes with rounded edges and corners. Soft edges catch
## the light, which is most of what makes simple shapes read as toys instead of
## grey boxes. Used by tools/make_meshes.gd, which saves the results as
## resources, so the game never builds meshes at run time.


## size: full box size. radius: edge rounding (clamped to fit). segments: steps
## per rounded edge (2–3 is plenty on a phone). UV is the position on the face
## in metres, so a world-scale texture or shader pattern lines up on every part.
static func build(size: Vector3, radius: float, segments: int = 3) -> ArrayMesh:
	var half: Vector3 = size * 0.5
	var r: float = minf(radius, minf(half.x, minf(half.y, half.z)))
	var inner: Vector3 = half - Vector3(r, r, r)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Each face: (normal axis, sign, u axis, v axis).
	var faces: Array = [
		[0, 1.0, 2, 1], [0, -1.0, 1, 2],
		[1, 1.0, 0, 2], [1, -1.0, 2, 0],
		[2, 1.0, 1, 0], [2, -1.0, 0, 1],
	]
	for face: Array in faces:
		_add_face(st, face[0], face[1], face[2], face[3], half, inner, r, segments)
	st.index()
	return st.commit()


## A ramp: the same shape as PrismMesh with left_to_right = 0 (the slope rises
## towards -X, the tall side is at x = -size.x / 2), with rounded edges. It is a
## rounded triangle profile in XY, extruded along Z with rounded ends.
static func build_wedge(size: Vector3, radius: float, segments: int = 3) -> ArrayMesh:
	var h: Vector3 = size * 0.5
	var r: float = minf(radius, minf(h.x, minf(h.y, h.z)) * 0.5)
	# Outer triangle (counter-clockwise seen from +Z) and its outward edge normals.
	var outer: Array[Vector2] = [Vector2(-h.x, -h.y), Vector2(h.x, -h.y), Vector2(-h.x, h.y)]
	var normals: Array[Vector2] = []
	for i: int in 3:
		var edge: Vector2 = outer[(i + 1) % 3] - outer[i]
		normals.append(Vector2(edge.y, -edge.x).normalized())
	# Inner triangle: every edge moved in by r. Its rounded outline is the profile.
	var inner: Array[Vector2] = []
	for i: int in 3:
		var prev: int = (i + 2) % 3
		inner.append(_intersect(normals[prev], normals[prev].dot(outer[prev]) - r,
			normals[i], normals[i].dot(outer[i]) - r))
	var profile: Array[Vector2] = []
	var profile_normals: Array[Vector2] = []
	for i: int in 3:
		var from: float = normals[(i + 2) % 3].angle()
		var to: float = normals[i].angle()
		var turn: float = wrapf(to - from, 0.0, TAU)
		for k: int in segments + 1:
			var n := Vector2.from_angle(from + turn * float(k) / segments)
			profile.append(inner[i] + n * r)
			profile_normals.append(n)
	# Rings along Z: back cap edge -> back side -> front side -> front cap edge.
	var rings: Array = []
	var depth: float = h.z - r
	for k: int in range(segments, -1, -1):
		rings.append([-depth, -1.0, PI * 0.5 * float(k) / segments])
	for k: int in segments + 1:
		rings.append([depth, 1.0, PI * 0.5 * float(k) / segments])
	var points: Array[Vector3] = []
	var point_normals: Array[Vector3] = []
	for ring: Array in rings:
		var c: float = cos(ring[2])
		var s: float = sin(ring[2])
		for j: int in profile.size():
			var n2: Vector2 = profile_normals[j]
			var n := Vector3(n2.x * c, n2.y * c, ring[1] * s)
			var base: Vector2 = profile[j] - n2 * r
			points.append(Vector3(base.x, base.y, ring[0]) + n * r)
			point_normals.append(n)
	# Rounding the thin toe of the ramp pulls it back (by over 3 × r), which would
	# leave a gap where carts drive on. Stretch the shape back to the full prism
	# size instead; the rounding changes very little.
	var low := Vector3.INF
	var high := -Vector3.INF
	for p: Vector3 in points:
		low = low.min(p)
		high = high.max(p)
	var stretch: Vector3 = size / (high - low)
	for i: int in points.size():
		points[i] = (points[i] - low) * stretch - h
		point_normals[i] = (point_normals[i] / stretch).normalized()
	var caps: Array[Vector2] = []
	for v: Vector2 in inner:
		caps.append((v - Vector2(low.x, low.y)) * Vector2(stretch.x, stretch.y) - Vector2(h.x, h.y))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cols: int = profile.size()
	for row: int in rings.size() - 1:
		for j: int in cols:
			var a: int = row * cols + j
			var b: int = row * cols + (j + 1) % cols
			_quad(st, [points[a], points[b], points[b + cols], points[a + cols]],
				[point_normals[a], point_normals[b], point_normals[b + cols], point_normals[a + cols]])
	for sign: float in [-1.0, 1.0]:
		var z: float = sign * h.z
		var cap: Array[Vector3] = []
		for v: Vector2 in caps:
			cap.append(Vector3(v.x, v.y, z))
		var n := Vector3(0, 0, sign)
		_triangle(st, cap, [n, n, n])
	st.index()
	return st.commit()


static func _intersect(n1: Vector2, d1: float, n2: Vector2, d2: float) -> Vector2:
	## Where the lines n1·p = d1 and n2·p = d2 cross.
	var det: float = n1.x * n2.y - n1.y * n2.x
	return Vector2((d1 * n2.y - d2 * n1.y) / det, (n1.x * d2 - n2.x * d1) / det)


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
	for y: int in vs.size() - 1:
		for x: int in cols - 1:
			var a: int = y * cols + x
			var quad: Array[int] = [a, a + 1, a + cols + 1, a + cols]
			_quad(st, [grid[quad[0]], grid[quad[1]], grid[quad[2]], grid[quad[3]]],
				[normals[quad[0]], normals[quad[1]], normals[quad[2]], normals[quad[3]]], ua, va)


## Adds a quad as two triangles wound so they face along their normals (Godot
## draws clockwise triangles as front faces). Quads that collapsed to a line at
## rounded corners are skipped.
static func _quad(st: SurfaceTool, p: Array, n: Array, ua: int = 0, va: int = 1) -> void:
	if (p[0] as Vector3).is_equal_approx(p[1]) and (p[3] as Vector3).is_equal_approx(p[2]):
		return
	if (p[0] as Vector3).is_equal_approx(p[3]) and (p[1] as Vector3).is_equal_approx(p[2]):
		return
	var across: Vector3 = ((p[2] as Vector3) - p[0]).cross((p[3] as Vector3) - p[1])
	var order: Array[int] = [0, 1, 2, 0, 2, 3]
	if across.dot((n[0] as Vector3) + n[2]) > 0.0:
		order = [0, 2, 1, 0, 3, 2]
	for i: int in order:
		_vertex(st, p[i], n[i], ua, va)


static func _triangle(st: SurfaceTool, p: Array, n: Array) -> void:
	var face: Vector3 = ((p[1] as Vector3) - p[0]).cross((p[2] as Vector3) - p[0])
	var order: Array[int] = [0, 1, 2]
	if face.dot(n[0]) > 0.0:
		order = [0, 2, 1]
	for i: int in order:
		_vertex(st, p[i], n[i], 0, 1)


static func _vertex(st: SurfaceTool, pos: Vector3, normal: Vector3, ua: int, va: int) -> void:
	st.set_normal(normal)
	st.set_uv(Vector2(pos[ua], pos[va]))
	st.add_vertex(pos)
