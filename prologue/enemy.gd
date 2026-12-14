extends "res://prologue/lane_body.gd"

var kind := "rat"
var hp := 30
var max_hp := 30
var facing := -1
var behavior := "track"
var timer := 0.0
var clock := 0.0
var flash := 0.0
var stunned := 0.0
var shield := false
var integrity := 36
var bounty_paid := false
var attack_no := 0
var attack_type := 0
var landed := false
var spawn_x := 0.0
var s: Sprite3D
var tell := Label3D.new()
var meter := Label3D.new()
var radius := 22.0

func _ready() -> void:
	spawn_x = lane_pos.x
	max_hp = {"rat":29,"merc":40,"guard":78,"mantis":270}[kind]
	hp = max_hp
	radius = {"rat":25.0,"merc":21.0,"guard":29.0,"mantis":63.0}[kind]
	shield = kind=="guard"
	collision_layer = 4
	collision_mask = 1
	make_capsule(radius*.65/PPM, .61 if kind=="rat" else 1.24)
	s = make_sprite()
	add_child(tell)
	tell.text = "!"
	tell.modulate = Color("#ff4639")
	tell.font_size = 64
	tell.pixel_size = .010
	tell.outline_size = 7
	tell.visible = false
	add_child(meter)
	meter.font_size = 32
	meter.pixel_size = .006
	meter.modulate = Color("#e8cd85")
	pose(0)

func pose(id: int) -> void:
	var tex := kind+str(id) if kind!="merc" else "merc"
	s.texture = arena.game.art[tex]
	var height := s.texture.get_height()*(1.10 if kind=="mantis" else .97)/PPM
	s.pixel_size = height/s.texture.get_height()
	s.position.y = height*.5
	s.flip_h = facing>0 if kind in ["mantis","rat"] else facing<0
	s.rotation.z = facing*(.13 if behavior=="strike" else -.07 if behavior=="windup" else 0.0)
	s.modulate = Color(1.6,1.4,1.2) if flash>0 else (Color("#ff7268") if behavior=="windup" and stunned<=0 else Color.WHITE)
	tell.position.y = height+.36
	tell.visible = behavior=="windup" and stunned<=0
	meter.position.y = height+.06
	meter.text = "◇" if shield else ("━".repeat(ceili(5.0*hp/max_hp)) if hp<max_hp and kind!="mantis" else "")

func stagger(seconds: float) -> void:
	stunned = maxf(stunned,seconds)
	behavior = "recover"
	timer = stunned + .22

func impact(dmg: int,source: String) -> void:
	if hp<=0: return
	var kit = arena.game.kit
	if behavior=="windup" and source=="shot":
		shield = false
		stagger(kit.COUNTER_STUN + (kit.INTEL_STUN if kit.intel else 0.0))
		arena.hitstop = kit.HITSTOP
		arena.game.city.recoil=2.9
		arena.effect("break",lane_pos+Vector2(0,-60),facing)
		arena.game.sound("break")
		kit.counters += 1
		var message := "红光反制　·　失衡"
		if not bounty_paid:
			kit.reward(kit.COUNTER_PAY)
			bounty_paid = true
			message += "　+%d 信用点" % kit.COUNTER_PAY
		arena.game.notify(message)
	elif shield:
		integrity -= dmg
		dmg = maxi(1,roundi(dmg*.30))
		shield = integrity > 0
		arena.game.sound("armor" if shield else "break")
		arena.effect("shield" if shield else "break",lane_pos+Vector2(0,-50),facing)
	elif source=="blade" and stunned>0:
		dmg = roundi(dmg*kit.EXPOSED_BLADE)
	flash = .13
	hp = maxi(0,hp-dmg)
	if hp==0:
		defeat()
	elif kind=="mantis" and not arena.phase_two and hp<=max_hp*.40:
		arena.enter_phase()

func defeat() -> void:
	hp = 0
	arena.enemy_down(self)
	queue_free()

func _physics_process(dt: float) -> void:
	if arena.game.mode!="play" or arena.finishing>0 or arena.hitstop>0 or hp<=0: return
	clock += dt
	flash -= dt
	stunned -= dt
	var distance: float = arena.hero.lane_pos.x-lane_pos.x
	var boss := kind=="mantis"
	var reach := 130.0 if boss else (64.0 if kind=="guard" else 49.0)
	var speed := 80.0 if boss else (118.0 if kind=="rat" else 73.0)
	lane_speed.x = 0
	timer -= dt
	if stunned<=0:
		match behavior:
			"track":
				facing = -1 if distance<0 else 1
				if absf(distance)<reach or (boss and absf(distance)<520 and timer<-.9):
					behavior = "windup"
					attack_type = attack_no%3 if boss else 0
					attack_no += 1
					timer = (.58 if arena.phase_two else .86) if boss else .56
					landed = false
				elif absf(distance)<620:
					lane_speed.x = facing*speed
			"windup":
				if timer<=0:
					behavior = "strike"
					timer = .46 if boss else .20
					if boss and attack_type==2:
						arena.wave(lane_pos+Vector2(0,-5),facing)
			"strike":
				if not boss or attack_type!=2:
					lane_speed.x = facing*(560 if boss and attack_type==1 else (220 if kind=="rat" else 125))
					var lead: float = (arena.hero.lane_pos.x-lane_pos.x)*facing
					if not landed and lead>=-radius and lead<reach+18 and absf(arena.hero.lane_pos.y-lane_pos.y)<(100 if boss else 60):
						landed = true
						arena.hero.damage(18 if boss else (12 if kind=="guard" else 8))
				if timer<=0:
					behavior = "recover"
					timer = .80 if boss else .63
			"recover":
				if timer<=0: behavior = "track"
	if arena.game.chapter=="market" and lane_speed.x!=0 and is_on_floor():
		var toe := lane_pos + Vector2(lane_speed.x*dt + signf(lane_speed.x)*radius*.70,-3)
		var ground := PhysicsRayQueryParameters3D.create(arena.world_point(toe),arena.world_point(toe+Vector2(0,18)),collision_mask)
		if get_world_3d().direct_space_state.intersect_ray(ground).is_empty():
			lane_speed.x = 0
	lane_speed.y = minf(600,lane_speed.y+1400*dt)
	move_and_slide()
	if arena.game.chapter=="market" and lane_pos.y>arena.FALL_LIMIT_Y:
		defeat()
		return
	lane_pos.x = clampf(lane_pos.x,60,arena.length-55)
	var frame := 0
	if behavior=="windup": frame = 1
	elif behavior=="strike": frame = 2
	elif kind=="rat" and absf(lane_speed.x)>5: frame = int(clock*8)%2
	pose(frame)
