extends Control

const SCREEN := Color("#10151b")
const PANEL := Color("#161e27")
const BORDER := Color("#344650")
const INK := Color("#edf3ed")
const FAINT := Color("#acbdc1")
const CURB := Color("#405345")
const MAIN := Color("#a6c6a0")
const LOT := Color("#26313b")
const OUTLINE := Color("#465765")
const MARK := Color("#f5ca7d")

@onready var roads: Node3D = $"../../Roads"
@onready var parcels: Node3D = $"../../Parcels"
@onready var lots: Node3D = $"../../BuildingMasses"
@onready var landmarks: Node3D = $"../../Landmarks"
@onready var player: CharacterBody3D = $"../../Player"

var typeface := SystemFont.new()
var world_bounds := Rect2()
var facing := Vector2.UP


func _ready() -> void:
	typeface.font_names = PackedStringArray(["Microsoft YaHei UI", "Microsoft YaHei", "Noto Sans CJK SC"])
	typeface.font_weight = 500
	for road: MeshInstance3D in roads.get_children():
		var cell := _world_rect(road)
		world_bounds = cell if not world_bounds.has_area() else world_bounds.merge(cell)
	visibility_changed.connect(queue_redraw)


func _process(_delta: float) -> void:
	if not is_visible_in_tree():
		return
	var velocity := player.get_real_velocity()
	var horizontal := Vector2(velocity.x, velocity.z)
	if horizontal.length_squared() > 0.04:
		facing = horizontal.normalized()
	queue_redraw()


func _draw() -> void:
	if not is_node_ready() or not world_bounds.has_area():
		return
	var screen := Rect2(Vector2.ZERO, size)
	draw_rect(screen, SCREEN)
	var margin := maxf(27.0, size.x * 0.032)
	var panel := Rect2(margin, 90.0, size.x - margin * 2.0, size.y - 137.0)
	draw_rect(panel, PANEL)
	draw_rect(panel, BORDER, false, 1.0)
	_caption(Vector2(margin, 51), "枢纽区  /  街道路线", 27, INK)

	var map_area := Rect2(panel.position + Vector2(32, 39), Vector2(panel.size.x * 0.60 - 32, panel.size.y - 66))
	var scale_m := minf(map_area.size.x / world_bounds.size.x, map_area.size.y / world_bounds.size.y)
	var offset := map_area.get_center() - world_bounds.get_center() * scale_m

	for piece: MeshInstance3D in roads.get_children():
		var region := _map_rect(piece, scale_m, offset)
		draw_rect(region, MAIN if piece.name == "MiddleStreet" else Color("#83a992"))
	draw_rect(Rect2(offset + world_bounds.position * scale_m, world_bounds.size * scale_m), CURB, false, 2.0)
	for parcel: MeshInstance3D in parcels.get_children():
		var region := _map_rect(parcel, scale_m, offset)
		draw_rect(region, LOT)
		draw_rect(region, OUTLINE, false, 1.0)
	for mass: MeshInstance3D in lots.get_children():
		var region := _map_rect(mass, scale_m, offset)
		draw_rect(region, Color("#354351"))
		draw_rect(region, Color("#506371"), false, 1.0)
	for parcel: MeshInstance3D in parcels.get_children():
		var region := _map_rect(parcel, scale_m, offset)
		var label := "北地块" if parcel.name == "NorthParcel" else "南地块"
		_center(region.get_center() + Vector2(0, 4), label, 15, INK)
	for point: Marker3D in landmarks.get_children():
		var p := point.global_position
		var pixel := offset + Vector2(p.x, p.z) * scale_m
		if point.name == "SouthEntry":
			draw_circle(pixel + Vector2(0, 13), 4, BORDER)
			_center(pixel + Vector2(0, 32), "枢纽入口", 13, FAINT)
		elif point.name == "DispatchFront":
			draw_circle(pixel, 4.8, Color("#26332a"))
			draw_circle(pixel, 2.9, MAIN)
	var foot := player.global_position
	var hero := offset + Vector2(foot.x, foot.z) * scale_m
	var side := facing.orthogonal()
	draw_circle(hero, 11, Color("#15201a"))
	draw_colored_polygon(PackedVector2Array([
		hero + facing * 8.4,
		hero - facing * 5.6 + side * 5.1,
		hero - facing * 2.9,
		hero - facing * 5.6 - side * 5.1,
	]), MARK)

	var right := panel.position.x + panel.size.x * 0.65
	var top := panel.position.y + 58.0
	var north := offset + Vector2(-world_bounds.size.x * 0.5 - 2.2, -world_bounds.size.y * 0.5) * scale_m
	draw_line(north + Vector2(0, 18), north, FAINT, 1.2)
	draw_colored_polygon(PackedVector2Array([north, north + Vector2(-4, 7), north + Vector2(4, 7)]), FAINT)
	_center(north + Vector2(0, -7), "北", 13, FAINT)

	_caption(Vector2(right, top), "街区尺寸", 17, INK)
	_caption(Vector2(right, top + 30), "%d × %d m" % [world_bounds.size.x, world_bounds.size.y], 26, INK)
	var middle := _world_rect(roads.get_node("MiddleStreet"))
	var north_street := _world_rect(roads.get_node("NorthStreet"))
	_caption(Vector2(right, top + 66), "普通街道  %d m" % north_street.size.y, 15, FAINT)
	_caption(Vector2(right, top + 91), "中横街      %d m" % middle.size.y, 15, FAINT)
	draw_line(Vector2(right, top + 110), Vector2(panel.end.x - 34, top + 110), BORDER, 1)
	draw_circle(Vector2(right + 7, top + 138), 5, MARK)
	_caption(Vector2(right + 22, top + 143), "当前位置", 15, FAINT)
	draw_circle(Vector2(right + 7, top + 165), 4.8, Color("#26332a"))
	draw_circle(Vector2(right + 7, top + 165), 2.9, MAIN)
	_caption(Vector2(right + 22, top + 170), "调度值班室入口", 15, FAINT)
	_caption(Vector2(margin, size.y - 18), "WASD  移动     M  关闭路线图", 14, FAINT)


func _world_rect(piece: MeshInstance3D) -> Rect2:
	var p := piece.global_position
	var size_3d := piece.get_aabb().size
	var span := Vector2(size_3d.x, size_3d.z)
	return Rect2(Vector2(p.x, p.z) - span * .5, span)


func _map_rect(piece: MeshInstance3D, scale_m: float, offset: Vector2) -> Rect2:
	var cell := _world_rect(piece)
	return Rect2(offset + cell.position * scale_m, cell.size * scale_m)


func _caption(pos: Vector2, value: String, point_size: int, shade: Color) -> void:
	draw_string(typeface, pos, value, HORIZONTAL_ALIGNMENT_LEFT, -1.0, point_size, shade)


func _center(pos: Vector2, value: String, point_size: int, shade: Color) -> void:
	var text_width := typeface.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, point_size).x
	_caption(pos - Vector2(text_width * 0.5, 0), value, point_size, shade)

