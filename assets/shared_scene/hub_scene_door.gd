extends Area3D

@export_file("*.tscn") var destination: String
@export var player: CharacterBody3D
@export var prompt: Label
@export var return_point: Marker3D
@export var arrival_facing := "down"
@export var blocking_overlay: Control


func _ready() -> void:
	body_entered.connect(_refresh_prompt.unbind(1))
	body_exited.connect(_refresh_prompt.unbind(1))
	if blocking_overlay:
		blocking_overlay.visibility_changed.connect(_refresh_prompt)


func place_arriving_player() -> bool:
	if GameState.arrival_from != destination:
		return false
	player.global_position = return_point.global_position
	player.set("facing", arrival_facing)
	GameState.arrival_from = ""
	return true


func _unhandled_input(event: InputEvent) -> void:
	if prompt.visible and event.is_action_pressed("interact") and not event.is_echo():
		get_viewport().set_input_as_handled()
		GameState.travel(get_tree(), destination)


func _refresh_prompt() -> void:
	prompt.visible = overlaps_body(player) and (not blocking_overlay or not blocking_overlay.visible)
