extends Control

const Appearance = preload("res://prologue/ritsu/appearance.gd")
const WALK := {"front": ["front0","front1","front2","front1"],
	"back": ["back0","back1","back2","back1"], "side": ["run0","run1","run2","run3"]}
const DOOR_POINT := Vector2(0, 0.96)
const TERMINAL_POINT := Vector2(-3.16, -1.56)
const DESK_POINT := Vector2(5.97, -1.12)
const BED_POINT := Vector2(3.33, -0.79)
const STORE_CAMERA := Vector3(-2.70, 1.42, 4.56)
const CABIN_CAMERA := Vector3(3.74, 1.42, 5.22)
const CAMERA_TRAVEL_TIME := 0.70

@onready var player: CharacterBody3D = $RoomView/Player
@onready var sprite: Sprite3D = $RoomView/Player/Actor
@onready var camera: Camera3D = $RoomView/Camera
@onready var room_frame: AtlasTexture = $Frame.texture
@onready var door: Node3D = $RoomView/Interior/SlidingDoor
@onready var hint: Label = $Hint

@export_group("精建模型")
@export var travel_case_model: PackedScene
@export var berth_model: PackedScene
@export var swivel_chair_model: PackedScene

var facing := "front"
var mirrored := false
var stride := 0.0
var door_open := false
var cabin_view := false
var camera_progress := 0.0
var message := "WASD 移动　·　靠近物件按 F"
var message_time := 3.5
var near := ""

func _ready() -> void:
	for anchor_name in ["TravelCase", "TravelCaseSmall", "TravelCaseStack"]:
		replace_proxy($RoomView/Interior/Storeroom.get_node(anchor_name), travel_case_model)
	replace_proxy($RoomView/Interior/Cabin/Berth, berth_model)
	replace_proxy($RoomView/Interior/Cabin/SwivelChair, swivel_chair_model)
	Appearance.setup(sprite)
	Appearance.show_pose(sprite, facing, false, false, false)
	place_room_camera()
	frame_player()

func replace_proxy(anchor: Node3D, model: PackedScene) -> void:
	if model:
		var proxy: Node3D = anchor.get_node("Proxy")
		var visual: Node3D = model.instantiate()
		visual.scale = proxy.scale
		anchor.add_child(visual)
		proxy.queue_free()

func _physics_process(dt: float) -> void:
	var move := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	player.velocity = Vector3(move.x * 2.45, player.velocity.y - 18.0 * dt, move.y * 2.45)
	player.move_and_slide()
	animate_actor(move, dt)
	var feet := Vector2(player.position.x, player.position.z)
	update_interaction(feet)
	if Input.is_action_just_pressed("interact"):
		match near:
			"door":
				door_open = true
				message_time = 0.0
			"terminal": say("库存终端　/　工具箱与旅行箱均已登记。")
			"desk": say("个人终端　/　本地工作区已解锁。")
			"bed": say("床侧面板　/　休眠舱处于待机状态。")
	if feet.distance_to(DOOR_POINT) > 1.65:
		door_open = false
	door.position.z = move_toward(door.position.z, -0.96 if door_open else 0.96, 4.5*dt)
	if feet.x > 0.11:
		cabin_view = true
	elif feet.x < -0.11:
		cabin_view = false
	var destination := 1.0 if cabin_view else 0.0
	if camera_progress != destination:
		camera_progress = move_toward(camera_progress, destination, dt / CAMERA_TRAVEL_TIME)
		place_room_camera()
	frame_player()
	message_time -= dt
	if message_time > 0:
		hint.text = message
	else:
		match near:
			"door": hint.text = "穿过舱门" if door_open else "F　开启舱门"
			"terminal": hint.text = "F　查询库存"
			"desk": hint.text = "F　查看个人终端"
			"bed": hint.text = "F　查看床侧面板"
			_: hint.text = ""

func animate_actor(move: Vector2, dt: float) -> void:
	var pose := facing
	if move != Vector2.ZERO:
		if absf(move.x) >= absf(move.y):
			facing = "side"
			mirrored = move.x < 0
		else:
			facing = "back" if move.y < 0 else "front"
			mirrored = false
		stride += dt * 8.2
		pose = WALK[facing][int(stride) % 4]
	Appearance.show_pose(sprite, pose, false, false, mirrored)

func place_room_camera() -> void:
	var weight := smoothstep(0.0, 1.0, camera_progress)
	camera.position = STORE_CAMERA.lerp(CABIN_CAMERA, weight)
	var visible_fov := lerpf(45.0, 47.0, weight)
	var height_ratio := camera.get_viewport().get_visible_rect().size.y / room_frame.region.size.y
	camera.fov = rad_to_deg(2.0 * atan(tan(deg_to_rad(visible_fov) * 0.5) * height_ratio))

func frame_player() -> void:
	# Keep the 3D samples fixed. At the edges, scroll the finished image in whole pixels.
	var margin := (camera.get_viewport().get_visible_rect().size - room_frame.region.size) * 0.5
	var feet := camera.unproject_position(player.position) - margin
	var pixels_per_unit := room_frame.region.size.y / 270.0
	var scroll := feet - feet.clamp(Vector2(98, 108) * pixels_per_unit, Vector2(382, 239) * pixels_per_unit)
	room_frame.region.position = (margin + scroll.clamp(-margin, margin)).round()

func update_interaction(feet: Vector2) -> void:
	near = ""
	if feet.distance_to(DOOR_POINT) < 1.16: near = "door"
	elif feet.x < 0 and feet.distance_to(TERMINAL_POINT) < 1.05: near = "terminal"
	elif feet.x > 0 and feet.distance_to(DESK_POINT) < 1.0: near = "desk"
	elif feet.x > 0 and feet.distance_to(BED_POINT) < 0.91: near = "bed"

func say(line: String) -> void:
	message = line
	message_time = 2.8
