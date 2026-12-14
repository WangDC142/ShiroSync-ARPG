extends CharacterBody2D

signal form_changed

enum Form { DISGUISED, TRANSFORMING, ACTIVE }

const MAX_HEALTH := 3

@onready var sprite: AnimatedSprite2D = $Sprite
@onready var hurtbox: Area2D = $Hurtbox
@onready var disguise_shape: CollisionShape2D = $Hurtbox/DisguiseShape
@onready var beast_shape: CollisionShape2D = $Hurtbox/BeastShape

var form := Form.DISGUISED
var facing := "down"
var health := MAX_HEALTH:
	set(value):
		health = value
		queue_redraw()


func _ready() -> void:
	sprite.animation_finished.connect(_on_transform_finished)
	sprite.play(&"disguised")


func start_transform() -> void:
	if form != Form.DISGUISED:
		return
	form = Form.TRANSFORMING
	_update_hurtbox()
	sprite.play(&"transform")
	form_changed.emit()


func receive_hit() -> bool:
	if form == Form.DISGUISED:
		start_transform()
	if form != Form.ACTIVE:
		return false

	health -= 1
	return true


func reset_form() -> void:
	form = Form.DISGUISED
	_update_hurtbox()
	health = MAX_HEALTH
	facing = "down"
	sprite.play(&"disguised")
	form_changed.emit()


func get_hurt_bounds() -> Rect2:
	var shape_node := disguise_shape if form == Form.DISGUISED else beast_shape
	return shape_node.global_transform * shape_node.shape.get_rect()


func _update_hurtbox() -> void:
	var disguised := form == Form.DISGUISED
	disguise_shape.set_deferred("disabled", not disguised)
	beast_shape.set_deferred("disabled", disguised)


func face(direction: Vector2, moving: bool = false) -> void:
	if absf(direction.x) > absf(direction.y):
		facing = "left" if direction.x < 0.0 else "right"
	elif not is_zero_approx(direction.y):
		facing = "up" if direction.y < 0.0 else "down"

	var motion := "walk_" if moving else "idle_"
	var animation := StringName(motion + facing)
	if sprite.animation != animation or not sprite.is_playing():
		sprite.play(animation)


func _on_transform_finished() -> void:
	if form == Form.TRANSFORMING:
		form = Form.ACTIVE
		face(Vector2.DOWN)
		queue_redraw()
		form_changed.emit()


func _draw() -> void:
	if form != Form.ACTIVE:
		return
	for segment in range(MAX_HEALTH):
		var fill := Color("#e98083") if segment < health else Color("#3b2b3e")
		draw_rect(Rect2(-17 + segment * 12, -81, 10, 4), fill)
