extends "res://scene_view_3d.gd"

const Projectile := preload("res://battle_projectile.gd")
const BeastController := preload("res://fault_beast.gd")
const PixelActor := preload("res://pixel_actor.gd")
const BEAST_LABEL_HEIGHT := Vector3(0.0, 2.13, 0.0)

@onready var player: CharacterBody2D = $"../Player"
@onready var player_frames: AnimatedSprite2D = $"../Player/Sprite"
@onready var beast: BeastController = $"../FaultBeast"
@onready var old_fragment: Area2D = $"../Fragment"
@onready var old_slash: Polygon2D = $"../PlayerMelee"
@onready var old_warning: Polygon2D = $"../EnemyMelee"
@onready var old_aim: Line2D = $"../EnemyAimLine"
@onready var projectiles: Node2D = $"../Projectiles"
@onready var actor_rig: Node3D = $Stage/Set/Actors/Player
@onready var actor: PixelActor = $Stage/Set/Actors/Player/Portrait
@onready var beast_rig: Node3D = $Stage/Set/Actors/Beast
@onready var beast_actor: PixelActor = $Stage/Set/Actors/Beast/Portrait
@onready var cabinet_case: Node3D = $Stage/Set/Actors/Beast/CabinetCase
@onready var beast_shadow: MeshInstance3D = $Stage/Set/Actors/Beast/Contact
@onready var neon: OmniLight3D = $Stage/Set/Actors/Beast/Neon
@onready var screen_light: OmniLight3D = $Stage/Set/Actors/Beast/ScreenSpill
@onready var fragment: Node3D = $Stage/Set/Actors/Fragment
@onready var fragment_core: Node3D = $Stage/Set/Actors/Fragment/Core
@onready var slash: MeshInstance3D = $Stage/Set/Battle/Slash
@onready var warning: MeshInstance3D = $Stage/Set/Battle/Warning
@onready var aim: MeshInstance3D = $Stage/Set/Battle/Aim
@onready var shots: Node3D = $Stage/Set/Battle/Shots
@onready var exit_anchor: Marker3D = $Stage/Set/Architecture/Exit/Prompt
@onready var flicker: SpotLight3D = $Stage/Set/Lighting/PlatformTube
@onready var exit_marker: Label = $"../WorldLabels/ExitMarker"
@onready var fragment_marker: Label = $"../WorldLabels/FragmentMarker"
@onready var beast_health: HBoxContainer = $"../WorldLabels/BeastHealth"

var shot_visuals: Dictionary[Projectile, MeshInstance3D] = {}
var shot_mesh := SphereMesh.new()


func _ready() -> void:
	shot_mesh.radius = 0.061
	shot_mesh.height = 0.122
	shot_mesh.radial_segments = 8
	shot_mesh.rings = 3
	projectiles.child_entered_tree.connect(_add_shot)
	projectiles.child_exiting_tree.connect(_remove_shot)
	super._ready()


func _update_scene() -> void:
	var time := Time.get_ticks_msec() * 0.001
	actor_rig.position = floor_position(player.position)
	actor.set_character(GameState.character_index)
	actor.show_frame(player_frames)
	actor.set_damage_tint(player.modulate)
	beast_rig.visible = beast.visible
	beast_rig.position = floor_position(beast.position)
	if beast.visible:
		var awakened := beast.form != BeastController.Form.DISGUISED
		cabinet_case.visible = not awakened or (beast.form == BeastController.Form.TRANSFORMING and beast.sprite.frame < 2)
		beast_shadow.scale.x = 0.60 if cabinet_case.visible else 1.0
		beast_actor.set_awakened(awakened)
		beast_actor.show_frame(beast.sprite)
		neon.light_color = Color("dd655e") if awakened else Color("c17792")
		neon.light_energy = 0.89 + 0.22 * sin(time * 8.4) if awakened else 0.48
		screen_light.light_energy = 0.64 if awakened else 1.02
	beast_health.visible = beast.visible and beast.form == BeastController.Form.ACTIVE
	if beast_health.visible:
		project_control(beast_health, beast_rig.position + BEAST_LABEL_HEIGHT)
		for segment in beast_health.get_child_count():
			beast_health.get_child(segment).color = Color("e98083") if segment < beast.health else Color("3b2b3e")
	fragment.visible = old_fragment.visible
	fragment.position = floor_position(old_fragment.position)
	fragment_core.rotation.y = time * 1.28
	fragment_core.position.y = 0.28 + 0.05 * sin(time * 2.9)
	if fragment_marker.visible:
		project_control(fragment_marker, fragment.position + Vector3(0.0, 0.91, 0.0))
	if exit_marker.visible:
		project_control(exit_marker, exit_anchor.global_position)
	_place_mark(slash, old_slash, old_slash.polygon[1].x, old_slash.polygon[2].y, 0.035)
	_place_mark(warning, old_warning, old_warning.polygon[1].x, old_warning.polygon[2].y, 0.048)
	_place_mark(aim, old_aim, old_aim.points[1].x, old_aim.width * 0.8, 0.06)
	flicker.light_energy = 2.9 + 0.13 * sin(time * 13.2) + 0.16 * sin(time * 2.2)
	for shot in shot_visuals:
		var visual := shot_visuals[shot]
		visual.visible = shot.visible
		visual.position = floor_position(shot.position) + Vector3(0.0, 0.23, 0.0)


func _place_mark(model: MeshInstance3D, source: Node2D, reach: float, width: float, height: float) -> void:
	model.visible = source.visible
	if not model.visible:
		return
	var start := floor_position(source.position)
	var forward := floor_position(source.to_global(Vector2(reach, 0.0))) - start
	var span := floor_position(source.to_global(Vector2(0.0, width * 2.0))) - start
	model.transform = Transform3D(Basis(forward, span, Vector3.UP), start + forward * 0.5 + Vector3.UP * height)


func _add_shot(shot: Projectile) -> void:
	var visual := MeshInstance3D.new()
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = shot.tint
	material.emission_enabled = true
	material.emission = shot.tint
	material.emission_energy_multiplier = 0.75
	visual.mesh = shot_mesh
	visual.material_override = material
	visual.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var heading := floor_position(shot.direction) - floor_position(Vector2.ZERO)
	visual.rotation.y = atan2(-heading.z, heading.x)
	visual.scale.x = 2.2
	visual.position = floor_position(shot.position) + Vector3(0.0, 0.23, 0.0)
	shots.add_child(visual)
	shot_visuals[shot] = visual


func _remove_shot(shot: Projectile) -> void:
	shot_visuals[shot].queue_free()
	shot_visuals.erase(shot)
