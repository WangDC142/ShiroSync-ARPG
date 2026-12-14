extends Sprite3D

const PIXEL_SHADER := preload("res://assets/shared_scene/pixel_actor.gdshader")
const Relief := preload("res://pixel_actor_relief.gd")
const FABRIC_TINTS: Array[Vector3] = [
	Vector3(0.94, 0.99, 1.04), # 律 · 墨蓝与白
	Vector3(0.94, 1.01, 1.035), # 悠 · 银白与青
	Vector3(1.03, 0.96, 1.045), # 绘茉 · 淡紫与灰黑
	Vector3(1.03, 0.98, 1.02), # 露娜 · 靛蓝与暖白
]

@export var cabinet := false
@export var use_relief := false

static var frame_meshes: Dictionary[Texture2D, ArrayMesh] = {}

var appearance := ShaderMaterial.new()
var palette_index := -1
var lit_joints := false
var relief: MeshInstance3D


func _ready() -> void:
	appearance.shader = PIXEL_SHADER
	appearance.set_shader_parameter("cabinet", cabinet)
	material_override = appearance
	if use_relief:
		appearance.set_shader_parameter("use_relief", true)
		layers = 0
		cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		relief = MeshInstance3D.new()
		relief.name = "PixelRelief"
		relief.scale = Vector3.ONE * pixel_size
		relief.material_override = appearance
		add_child(relief)


func show_frame(source: AnimatedSprite2D) -> void:
	var frame := source.sprite_frames.get_frame_texture(source.animation, source.frame)
	if frame == texture:
		return
	texture = frame
	if use_relief:
		if not frame_meshes.has(frame):
			frame_meshes[frame] = Relief.new().build(frame, source.animation, source.frame)
		relief.mesh = frame_meshes[frame]
	if frame is AtlasTexture:
		var region_frame := frame as AtlasTexture
		var sheet_size := region_frame.atlas.get_size()
		var uv_origin := region_frame.region.position / sheet_size
		var uv_size := region_frame.region.size / sheet_size
		appearance.set_shader_parameter("frame_sheet", region_frame.atlas)
		appearance.set_shader_parameter("frame_rect", Vector4(uv_origin.x, uv_origin.y, uv_size.x, uv_size.y))
	else:
		appearance.set_shader_parameter("frame_sheet", frame)
		appearance.set_shader_parameter("frame_rect", Vector4(0.0, 0.0, 1.0, 1.0))


func set_character(index: int) -> void:
	if index != palette_index:
		palette_index = index
		appearance.set_shader_parameter("fabric_tint", FABRIC_TINTS[index])


func set_damage_tint(tint: Color) -> void:
	if tint != modulate:
		modulate = tint
		appearance.set_shader_parameter("actor_tint", Vector3(tint.r, tint.g, tint.b))


func set_awakened(value: bool) -> void:
	if value != lit_joints:
		lit_joints = value
		appearance.set_shader_parameter("awakened", value)
