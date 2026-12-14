extends CharacterBody3D

const SPEED := 5.15
const CARDINALS := ["down", "left", "up", "right"]
const CHARACTER_SHEETS: Array[SpriteFrames] = [
	preload("res://assets/hub/ritsu.tres"),
	preload("res://assets/hub/you.tres"),
	preload("res://assets/hub/huimo.tres"),
	preload("res://assets/hub/luna.tres"),
]

@onready var sprite: AnimatedSprite3D = $Sprite
@onready var contact_shadow: MeshInstance3D = $ContactShadow

var facing := "up"


func _ready() -> void:
	if GameState.arrival_from.is_empty():
		GameState.character_index = 1
	GameState.character_changed.connect(_apply_character.unbind(1))
	_apply_character()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("switch_character") and not event.is_echo():
		GameState.cycle_character()
		get_viewport().set_input_as_handled()


func _physics_process(delta: float) -> void:
	var input := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var camera_basis := get_viewport().get_camera_3d().global_basis
	var right := Vector3(camera_basis.x.x, 0.0, camera_basis.x.z).normalized()
	var back := right.cross(Vector3.UP)
	var movement := (right * input.x + back * input.y) * SPEED
	velocity = Vector3(movement.x, velocity.y, movement.z)
	if not is_on_floor():
		velocity.y -= 22.0 * delta
	move_and_slide()
	if input != Vector2.ZERO:
		facing = _direction(input)
	if is_on_floor():
		contact_shadow.quaternion = Quaternion(Vector3.UP, get_floor_normal())
	_animate()


func _direction(input: Vector2) -> String:
	if absf(input.x) > absf(input.y):
		return "left" if input.x < 0.0 else "right"
	return "up" if input.y < 0.0 else "down"


func _apply_character() -> void:
	var previous_frame := sprite.frame
	var previous_progress := sprite.frame_progress
	sprite.sprite_frames = CHARACTER_SHEETS[GameState.character_index]
	_animate()
	var limit := sprite.sprite_frames.get_frame_count(sprite.animation) - 1
	sprite.set_frame_and_progress(mini(previous_frame, limit), previous_progress)


func _animate() -> void:
	var motion := "walk_" if Vector2(get_real_velocity().x, get_real_velocity().z).length_squared() > 0.04 else "idle_"
	var next := StringName(motion + facing)
	sprite.flip_h = facing == "right"
	if sprite.animation != next or not sprite.is_playing():
		var same_motion := String(sprite.animation).begins_with(motion)
		var old_frame := sprite.frame
		var old_progress := sprite.frame_progress
		sprite.play(next)
		if same_motion:
			sprite.set_frame_and_progress(old_frame, old_progress)
