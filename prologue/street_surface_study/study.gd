extends Node3D

@export var original_finishes: Dictionary[String, Material]
var original: Dictionary[MeshInstance3D, Material] = {}
var proposed: Dictionary[MeshInstance3D, Material] = {}
var using_study := false
var close_view := false

func _ready() -> void:
	for child in $Block/Street.get_children():
		if child is MeshInstance3D:
			var mesh := child as MeshInstance3D
			var key := str(mesh.name)
			if not original_finishes.has(key):
				key = key.rstrip("0123456789")
			if original_finishes.has(key):
				original[mesh] = original_finishes[key]
				proposed[mesh] = mesh.material_override
	set_study(true)
	set_view(false)

func set_study(enabled: bool) -> void:
	using_study = enabled
	for mesh: MeshInstance3D in original:
		mesh.material_override = proposed[mesh] if enabled else original[mesh]
	$Controls.text = ("新版" if enabled else "原版") + "    空格  对比材质       Tab  切换机位"

func set_view(close_up: bool) -> void:
	close_view = close_up
	var camera: Camera3D = $Camera
	camera.position = Vector3(4.9, 1.38, 9.68) if close_up else Vector3(6.2, 1.68, 5.9)
	camera.rotation_degrees = Vector3(-28.0, 4.0, 0.0) if close_up else Vector3(-13.0, 0.0, 0.0)
	camera.fov = 52.0

func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_SPACE: set_study(not using_study)
			KEY_TAB: set_view(not close_view)
