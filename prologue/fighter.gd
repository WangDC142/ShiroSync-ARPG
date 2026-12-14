extends "res://prologue/lane_body.gd"

const Appearance = preload("res://prologue/ritsu/appearance.gd")

var facing := 1
var state := "idle"
var action_time := 0.0
var action_total := 0.0
var dash_cool := 0.0
var shot_cool := 0.0
var guard_time := 0.0
var combo := 0
var combo_life := 0.0
var strike_fired := false
var clock := 0.0
var coyote := 0.0
var jump_buffer := 0.0
var air_dash := true
var sprite: Sprite3D
var game
var last_pose := ""
var climbing := false

func _ready() -> void:
	make_capsule(.21,1.50)
	collision_layer = 2
	collision_mask = 1
	sprite = make_sprite()
	Appearance.setup(sprite)
	pose("front")

func pose(id: String) -> void:
	last_pose = id
	var mirror := facing < 0 and (arena != null or id.begins_with("run") or id == "side")
	Appearance.show_pose(sprite, id, game.wears_armor(), arena != null, mirror)

func reset_actions() -> void:
	state = "idle"
	action_time = 0
	guard_time = 0
	dash_cool = 0
	shot_cool = 0
	combo_life = 0
	jump_buffer = 0
	air_dash = true
	climbing = false
	sprite.modulate = Color.WHITE
	velocity = Vector3.ZERO

func action(id: String,t: float) -> void:
	state = id
	action_time = t
	action_total = t
	strike_fired = false

func command(key: int) -> void:
	match key:
		KEY_SPACE: jump_buffer = .13
		KEY_SHIFT:
			if dash_cool<=0 and (is_on_floor() or air_dash):
				if not is_on_floor(): air_dash = false
				climbing = false
				action("dash",.22)
				dash_cool = .57
				guard_time = .26
				arena.effect("dash",lane_pos+Vector2(0,-37),facing)
				arena.game.sound("dash")
		KEY_J:
			if action_time<=.065 and not climbing:
				combo = (combo+1)%3 if combo_life>0 else 0
				combo_life = .68
				action("blade",.33 if combo<2 else .43)
		KEY_K:
			if shot_cool<=0 and state!="dash" and not climbing:
				action("shot",.20)
				shot_cool = .24
				arena.fire(lane_pos+Vector2(facing*31,-58),facing)

func damage(amount: int) -> void:
	if guard_time>0: return
	guard_time = .82
	arena.game.hurt(amount)
	arena.effect("hurt",lane_pos+Vector2(0,-40),-facing)
	arena.game.sound("hit")

func _physics_process(dt: float) -> void:
	if arena == null or arena.game.mode!="play" or arena.finishing>0 or arena.hitstop>0: return
	clock += dt
	var move: float = arena.game.axis("left","right")
	var vertical: float = arena.game.axis("up","down")
	action_time = maxf(0,action_time-dt)
	dash_cool -= dt
	shot_cool -= dt
	guard_time -= dt
	combo_life -= dt
	jump_buffer -= dt
	sprite.modulate.a = .47 if guard_time>.29 and int(clock*15)%2==0 else 1.0
	if is_on_floor():
		coyote = .10
		air_dash = true
	else: coyote -= dt
	var at_ladder: bool = arena.on_ladder(lane_pos)
	if at_ladder and vertical!=0 and state!="dash":
		climbing = true
	if climbing and (not at_ladder or (move!=0 and vertical==0)):
		climbing = false
	if jump_buffer>0 and (coyote>0 or climbing):
		climbing = false
		lane_speed.y = -508
		jump_buffer = 0
		coyote = 0
		arena.game.sound("jump")
		arena.effect("dust",lane_pos,facing)
	if action_time<=0: state = "idle"
	if move!=0 and state=="idle": facing = int(signf(move))
	if state=="dash":
		lane_speed = Vector2(facing*630,0)
		pose("dash")
	elif climbing:
		lane_pos.x = move_toward(lane_pos.x,arena.LADDER_X,240*dt)
		lane_speed = Vector2(0,vertical*159)
		var step := int(absf(lane_pos.y)/15)%2
		if last_pose!=("climb%d"%step) and vertical!=0:
			arena.game.sound("climb")
			arena.effect("grip",lane_pos+Vector2(0,-68),facing)
		pose("climb%d"%step)
		if lane_pos.y<=arena.DECK_Y+2 and vertical<0:
			lane_pos.y = arena.DECK_Y-2
			lane_pos.x = arena.LADDER_X+40
			lane_speed = Vector2.ZERO
			climbing = false
	elif state=="blade":
		lane_speed.x = facing*80*(action_time/action_total)
		lane_speed.y += 1420*dt
		var elapsed := action_total-action_time
		pose("windup" if elapsed<.085 else ("overhead" if combo==1 else ("follow" if combo==2 else "slash")))
		if elapsed>=.085 and not strike_fired:
			strike_fired = true
			arena.slash(lane_pos,facing,combo)
	elif state=="shot":
		lane_speed.x = move*90
		lane_speed.y += 1420*dt
		pose("shoot")
	else:
		lane_speed.x = move*234
		lane_speed.y = minf(720,lane_speed.y+1420*dt)
		if not is_on_floor(): pose("jump" if lane_speed.y<0 else "fall")
		elif move!=0: pose("run%d"%(int(clock*11)%4))
		else: pose("side")
	var landing := not is_on_floor() and lane_speed.y>240
	move_and_slide()
	if landing and is_on_floor():
		arena.effect("dust",lane_pos,facing)
		game.sound("land")
	lane_pos.x = clampf(lane_pos.x,arena.left_edge,arena.walk_limit())
	if lane_pos.y>arena.FALL_LIMIT_Y: arena.fall_reset()

