extends CharacterBody2D

const SPEED := 170.0
const FACING_DIRECTIONS := {
	"up": Vector2.UP,
	"down": Vector2.DOWN,
	"left": Vector2.LEFT,
	"right": Vector2.RIGHT,
}
const CHARACTER_FRAMES: Array[SpriteFrames] = [
	preload("res://assets/characters/ritsu.tres"),
	preload("res://assets/characters/haruka.tres"),
	preload("res://assets/characters/ema.tres"),
	preload("res://assets/characters/astra.tres"),
]

@export var character_frames: Array[SpriteFrames] = CHARACTER_FRAMES
@export var mirror_right := false

@onready var sprite: AnimatedSprite2D = $Sprite

var can_move := true
var facing := "down"


func _ready() -> void:
	GameState.character_changed.connect(_apply_character.unbind(1))
	_apply_character()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("switch_character"):
		GameState.cycle_character()


func _physics_process(_delta: float) -> void:
	var direction := _movement_input()
	velocity = direction * SPEED
	move_and_slide()

	_update_facing(direction)
	_update_animation()


func get_attack_direction() -> Vector2:
	_update_facing(_movement_input())
	_update_animation()
	return FACING_DIRECTIONS[facing]


func _movement_input() -> Vector2:
	if not can_move:
		return Vector2.ZERO
	return Input.get_vector("move_left", "move_right", "move_up", "move_down")


func _update_facing(direction: Vector2) -> void:
	if absf(direction.x) > absf(direction.y):
		facing = "left" if direction.x < 0.0 else "right"
	elif not is_zero_approx(direction.y):
		facing = "up" if direction.y < 0.0 else "down"


func _apply_character() -> void:
	sprite.sprite_frames = character_frames[GameState.character_index]
	_update_animation()


func _update_animation() -> void:
	sprite.flip_h = mirror_right and facing == "right"
	var motion := "walk_" if get_real_velocity().length_squared() > 1.0 else "idle_"
	var animation := StringName(motion + facing)
	if sprite.animation != animation or not sprite.is_playing():
		sprite.play(animation)
