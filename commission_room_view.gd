extends "res://scene_view_3d.gd"

const PixelActor := preload("res://pixel_actor.gd")

@onready var actor: PixelActor = $Stage/Set/Actor/Portrait
@onready var actor_base: Node3D = $Stage/Set/Actor
@onready var player: CharacterBody2D = $"../Player"
@onready var sprites: AnimatedSprite2D = $"../Player/Sprite"
@onready var prompts: Dictionary[Label, Marker3D] = {
	$"../WorldLabels/CoinMarker": $Stage/Set/Furniture/Table/PickupPrompt,
	$"../WorldLabels/StationMarker": $Stage/Set/Furniture/Terminal/InteractionPrompt,
	$"../WorldLabels/MetroMarker": $Stage/Set/Architecture/MetroDoor/InteractionPrompt,
}


func _update_scene() -> void:
	actor_base.position = floor_position(player.position)
	actor_base.visible = sprites.visible
	actor.set_character(GameState.character_index)
	actor.show_frame(sprites)
	for label in prompts:
		project_control(label, prompts[label].global_position)
