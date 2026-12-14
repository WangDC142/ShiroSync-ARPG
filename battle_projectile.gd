extends Node2D

signal hit

const WALL_MASK := 1

var direction: Vector2
var remaining_distance: float
var speed: float
var target: Area2D
var tint: Color
var aim_origin: Vector2


func _init(heading: Vector2, reach: float, flight_speed: float, victim: Area2D, attacker_origin: Vector2, color: Color) -> void:
	direction = heading
	remaining_distance = reach
	speed = flight_speed
	target = victim
	aim_origin = attacker_origin
	tint = color
	rotation = direction.angle()


func _physics_process(delta: float) -> void:
	var distance := minf(speed * delta, remaining_distance)
	var start := global_position
	var end := start + direction * distance
	var collision_mask := WALL_MASK
	var victim: Node2D = target.get_parent()
	if victim.visible and direction.dot(victim.global_position - aim_origin) > 0.0:
		collision_mask |= target.collision_layer

	var ray := PhysicsRayQueryParameters2D.create(start, end, collision_mask)
	ray.collide_with_areas = true
	ray.hit_from_inside = true
	var impact := get_world_2d().direct_space_state.intersect_ray(ray)
	if not impact.is_empty():
		queue_free()
		if impact["collider"] == target:
			hit.emit()
		return

	global_position = end
	remaining_distance -= distance
	if remaining_distance <= 0.0:
		queue_free()


func _draw() -> void:
	draw_line(Vector2(-11, 0), Vector2.ZERO, Color(tint, 0.36), 3.0)
	draw_circle(Vector2.ZERO, 4.0, tint)
