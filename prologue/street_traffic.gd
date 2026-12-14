extends Node3D

# Both ends lie beyond the camera's reach during street exploration.
const WEST_END := -19.0
const EAST_END := 39.0
const EASTBOUND_Z := 5.05
const WESTBOUND_Z := 2.53

@export_range(1.0, 15.0, 0.1) var cruise_speed := 5.5
@export_range(0.0, 30.0, 0.5) var quiet_seconds := 4.0

var passing_car: Node3D
var direction := 1
var next_car := 0
var speed := 0.0
var remaining_wait := 0.7
var bounds_by_car := {}

func _ready() -> void:
	for car: Node3D in get_children():
		var bounds := AABB()
		for mesh: MeshInstance3D in car.find_children("*", "MeshInstance3D", true, false):
			var part := global_transform.affine_inverse() * mesh.global_transform * mesh.get_aabb()
			bounds = bounds.merge(part) if bounds.has_volume() else part
		bounds_by_car[car] = AABB(bounds.position - car.position, bounds.size)
		car.hide()

func advance(dt: float, feet: Vector3) -> void:
	if passing_car == null:
		remaining_wait -= dt
		if remaining_wait > 0.0:
			return
		passing_car = get_child(next_car)
		next_car = (next_car + 1) % get_child_count()
		passing_car.rotation.y = 0.0 if direction > 0 else PI
		passing_car.position.x = WEST_END if direction > 0 else EAST_END
		passing_car.position.z = EASTBOUND_Z if direction > 0 else WESTBOUND_Z
		speed = cruise_speed
		passing_car.reset_physics_interpolation()
		passing_car.show()

	var bounds: AABB = bounds_by_car[passing_car]
	var player_offset := to_local(feet) - passing_car.position
	var gap := player_offset.x * direction - bounds.end.x - 0.55
	var target_speed := cruise_speed
	var crossing := absf(player_offset.z) < bounds.size.z * 0.5 + 0.45
	if crossing and player_offset.x * direction >= 0.0:
		# Brake to a stop in front of a pedestrian, then ease back up to speed.
		target_speed = minf(cruise_speed, sqrt(2.0 * 6.0 * maxf(gap, 0.0)))
	speed = move_toward(speed, target_speed, dt * (7.5 if speed > target_speed else 2.5))
	var travel := speed * dt
	if crossing and player_offset.x * direction >= 0.0:
		travel = minf(travel, maxf(gap, 0.0))
	passing_car.position.x += direction * travel
	if (direction > 0 and passing_car.position.x >= EAST_END) or (direction < 0 and passing_car.position.x <= WEST_END):
		passing_car.hide()
		passing_car = null
		direction = -direction
		remaining_wait = quiet_seconds + randf_range(0.0, 3.0)
