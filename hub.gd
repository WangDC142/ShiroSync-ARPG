extends Node2D

@onready var player: CharacterBody2D = $Depth/Player
@onready var sprite: AnimatedSprite2D = $Depth/Player/Sprite
@onready var shadow: Polygon2D = $Depth/Player/Shadow


func _enter_tree() -> void:
	if GameState.arrival_from.is_empty():
		GameState.character_index = 1
	$Depth/Player.facing = "up"


func _ready() -> void:
	_update_perspective()


func _process(_delta: float) -> void:
	_update_perspective()


func _update_perspective() -> void:
	# Sprites are about 44 px high on the back platforms and 76 px on the entry path.
	var depth := clampf(inverse_lerp(240.0, 836.0, player.position.y), 0.0, 1.0)
	sprite.scale = Vector2.ONE * lerpf(1.15, 1.98, depth)
	shadow.scale = Vector2.ONE * lerpf(0.68, 1.18, depth)
