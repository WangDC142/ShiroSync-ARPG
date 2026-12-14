extends RefCounted

const OPAQUE_ALPHA := 0.40
const EDGE_TINT := Color(0.86, 0.90, 0.94, 1.0)
const STEP_DEPTH: Array[float] = [-1.0, -0.47, 1.0, 0.47]

static var sheet_images: Dictionary[Texture2D, Image] = {}

var vertices := PackedVector3Array()
var normals := PackedVector3Array()
var colors := PackedColorArray()
var uvs := PackedVector2Array()
var indices := PackedInt32Array()


func build(texture: Texture2D, animation: StringName, frame: int) -> ArrayMesh:
	var sheet := texture
	var region := Rect2i(Vector2i.ZERO, Vector2i(texture.get_size()))
	if texture is AtlasTexture:
		var atlas := texture as AtlasTexture
		sheet = atlas.atlas
		region = Rect2i(atlas.region)
	if not sheet_images.has(sheet):
		sheet_images[sheet] = sheet.get_image()
	var image := sheet_images[sheet]
	var size := region.size
	var distance := _outline_distance(image, region)
	var stride := size.x + 2
	var count_x := size.x + 1
	var front := PackedVector3Array()
	var back := PackedVector3Array()
	front.resize(count_x * (size.y + 1))
	back.resize(front.size())
	var walk_depth := _walking_depth(animation, frame)
	var lean := 1.9 if animation == &"walk_down" else -1.5 if animation == &"walk_up" else 0.0
	for y in range(size.y + 1):
		for x in range(count_x):
			var above_left := y * stride + x
			var distance_to_edge := (
				distance[above_left] + distance[above_left + 1]
				+ distance[above_left + stride] + distance[above_left + stride + 1]
			) * 0.25
			if distance_to_edge == 0.0:
				continue
			var height := float(y) / float(size.y)
			var head := 1.0 - smoothstep(0.35, 0.56, height)
			var legs := smoothstep(0.64, 0.91, height)
			var rounded := sqrt(clampf(distance_to_edge * 0.16, 0.0, 1.0))
			var side := 2.0 * smoothstep(size.x * 0.42, size.x * 0.58, x) - 1.0
			var arms := smoothstep(0.32, 0.47, height) * (1.0 - smoothstep(0.53, 0.70, height))
			var stance := walk_depth * side * (legs - arms * 0.21)
			var crown := head * (1.0 - smoothstep(0.18, 0.48, height))
			var pitch := lean * (1.0 - smoothstep(0.21, 0.79, height))
			var center := Vector3(x - size.x * 0.5, size.y * 0.5 - y, stance + pitch - crown * 0.9)
			# The rounded head and torso get depth, while hair tips and sleeves stay thin.
			var thickness := 0.55 + rounded * (4.35 + 3.25 * head - 2.6 * legs)
			var index := y * count_x + x
			front[index] = center + Vector3(0.0, 0.0, thickness * 0.86)
			back[index] = center - Vector3(0.0, 0.0, thickness * 0.94)
	var sheet_size := Vector2(image.get_size())
	for y in range(size.y):
		for x in range(size.x):
			var cell := (y + 1) * stride + x + 1
			if distance[cell] == 0:
				continue
			var a := y * count_x + x
			var b := a + 1
			var c := b + count_x
			var d := a + count_x
			var ul := Vector2(region.position + Vector2i(x, y)) / sheet_size
			var lr := ul + Vector2.ONE / sheet_size
			var ur := Vector2(lr.x, ul.y)
			var ll := Vector2(ul.x, lr.y)
			_quad(front[a], front[b], front[c], front[d], ul, ur, lr, ll, Color.WHITE)
			_quad(back[b], back[a], back[d], back[c], ur, ul, ll, lr, EDGE_TINT)
			var texel := (ul + lr) * 0.5
			if distance[cell - 1] == 0:
				_rim(front[a], front[d], back[d], back[a], texel)
			if distance[cell + 1] == 0:
				_rim(front[c], front[b], back[b], back[c], texel)
			if distance[cell - stride] == 0:
				_rim(front[b], front[a], back[a], back[b], texel)
			if distance[cell + stride] == 0:
				_rim(front[d], front[c], back[c], back[d], texel)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


func _walking_depth(animation: StringName, frame: int) -> float:
	match animation:
		&"walk_down": return 7.0 * STEP_DEPTH[frame % STEP_DEPTH.size()]
		&"walk_up": return -7.0 * STEP_DEPTH[frame % STEP_DEPTH.size()]
		_: return 0.0


func _outline_distance(image: Image, region: Rect2i) -> PackedInt32Array:
	var stride := region.size.x + 2
	var distance := PackedInt32Array()
	distance.resize(stride * (region.size.y + 2))
	for y in range(1, region.size.y + 1):
		for x in range(1, region.size.x + 1):
			if image.get_pixelv(region.position + Vector2i(x - 1, y - 1)).a >= OPAQUE_ALPHA:
				var i := y * stride + x
				distance[i] = 1 + mini(distance[i - 1], distance[i - stride])
	for y in range(region.size.y, 0, -1):
		for x in range(region.size.x, 0, -1):
			var i := y * stride + x
			distance[i] = mini(distance[i], 1 + mini(distance[i + 1], distance[i + stride]))
	return distance


func _rim(a: Vector3, b: Vector3, c: Vector3, d: Vector3, uv: Vector2) -> void:
	_quad(a, b, c, d, uv, uv, uv, uv, EDGE_TINT)


func _quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, u: Vector2, v: Vector2, w: Vector2, x: Vector2, tint: Color) -> void:
	var index := vertices.size()
	var normal := (c - a).cross(b - a).normalized()
	vertices.append(a)
	vertices.append(b)
	vertices.append(c)
	vertices.append(d)
	uvs.append(u)
	uvs.append(v)
	uvs.append(w)
	uvs.append(x)
	for corner in range(4):
		normals.append(normal)
		colors.append(tint)
	indices.append(index)
	indices.append(index + 1)
	indices.append(index + 2)
	indices.append(index)
	indices.append(index + 2)
	indices.append(index + 3)
