extends CharacterBody3D
# Combat choreography uses the original sprite-pixel units on the world's XY plane.
const PPM := 56.0
var arena
var lane_pos: Vector2:
	get: return arena.project_lane(global_position)
	set(value): global_position = arena.world_point(value)
var lane_speed: Vector2:
	get: return Vector2(velocity.x,-velocity.y)*PPM
	set(value): velocity = Vector3(value.x,-value.y,0)/PPM

func make_sprite() -> Sprite3D:
	var sprite := Sprite3D.new()
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	sprite.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	sprite.pixel_size = 1.0/PPM
	add_child(sprite)
	return sprite

func make_capsule(radius: float,height: float) -> void:
	var capsule := CapsuleShape3D.new()
	capsule.radius = radius
	capsule.height = height
	var shape := CollisionShape3D.new()
	shape.shape = capsule
	shape.position.y = height/2.0
	add_child(shape)
	floor_snap_length = .10
