extends Node3D

const DOOR_TRAVEL := 1.88
const DOOR_TIME := 0.32
@onready var interior := $"../Interior"

@onready var left: AnimatableBody3D = $Frontage/Left
@onready var right: AnimatableBody3D = $Frontage/Right
@onready var opening_half_width: float = right.position.x * 2.0
@onready var frame_depth: float = -$YellowFrame/InnerEdge.position.z
var door_travel := 0.0
var opening := false
var camera_mix := 0.0
var exterior_fade := 0.0

func at_threshold(world_feet: Vector3) -> bool:
	var p := to_local(world_feet)
	return absf(p.y) < .8 and absf(p.x) < 1.32 and p.z > -.45

func contains_feet(world_feet: Vector3) -> bool:
	return interior.contains(interior.to_local(world_feet))

func update_passage(world_feet: Vector3, dt: float) -> void:
	var p := to_local(world_feet)
	# Keep the leaves open across the full opening, including a reversal on the sill.
	var clearance := 0.22 if opening else 0.0
	opening = (absf(p.y) < 1.0 and absf(p.x) < opening_half_width + clearance
		and p.z < 1.40 + clearance and p.z > -frame_depth - 0.35 - clearance)
	door_travel = move_toward(door_travel, float(opening), dt / DOOR_TIME)
	var offset := opening_half_width * 0.5 + DOOR_TRAVEL * smoothstep(0.0, 1.0, door_travel)
	left.position.x = -offset
	right.position.x = offset

	var depth := -p.z if contains_feet(world_feet) else 0.0
	# Passing behind either jamb also leaves the marked area. Keep the blending
	# continuous when walking diagonally out of the frame or backing up to it.
	var toward_side := smoothstep(opening_half_width * 0.65, $YellowFrame/Right.position.x, absf(p.x))
	var crossing := depth / lerpf(frame_depth, 0.28, toward_side)
	camera_mix = smoothstep(0.0, 0.33, crossing)
	exterior_fade = smoothstep(0.27, 1.0, crossing)
