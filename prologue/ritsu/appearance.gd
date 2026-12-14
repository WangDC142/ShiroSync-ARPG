extends RefCounted

const CASUAL := preload("res://prologue/ritsu/casual.png")
const ARMORED := preload("res://prologue/ritsu/armored.png")
const ACTION := preload("res://prologue/ritsu/action.png")
const WALK_FRAMES := {
	"front": 0, "front0": 1, "front1": 2, "front2": 3,
	"back": 4, "back0": 5, "back1": 6, "back2": 7,
	"side": 8, "run0": 9, "run1": 10, "run2": 11, "run3": 8,
}
const ACTION_FRAMES := {
	"dash": 2, "jump": 3, "fall": 4, "climb0": 5, "climb1": 6, "shoot": 7,
	"windup": 8, "slash": 9, "overhead": 10, "follow": 11,
}

static func setup(sprite: Sprite3D) -> void:
	sprite.shaded = true
	sprite.hframes = 4
	sprite.vframes = 3
	sprite.pixel_size = .0048
	# Every cell is 450 px tall with the soles on row 440.
	sprite.position.y = (440.0 - 225.0) * sprite.pixel_size

static func show_pose(sprite: Sprite3D, pose: String, armored: bool, combat: bool, mirrored: bool) -> void:
	var sheet := ARMORED if armored else CASUAL
	var index: int
	if ACTION_FRAMES.has(pose):
		sheet = ACTION
		index = ACTION_FRAMES[pose]
	elif combat and pose.begins_with("run"):
		sheet = ACTION
		index = pose.trim_prefix("run").to_int() % 2
	else:
		index = WALK_FRAMES[pose]
	if sprite.texture != sheet:
		sprite.texture = sheet
	sprite.frame = index
	sprite.flip_h = mirrored

