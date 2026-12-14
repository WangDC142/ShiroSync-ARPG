extends Node3D

const Enemy = preload("res://prologue/enemy.gd")
const FX = preload("res://prologue/impact_fx.gd")
const LADDER_X := 944.0
const DECK_Y := 302.0
const FLOOR := 435.0
const FALL_LIMIT_Y := 640.0
var game
var hero
var enemies: Array = []
var boss
var origin_x := 20.0
var lane_z := -2.1
var left_edge := 24.0
var length := 2880.0
var wave_id := 0
var defeated := 0
var phase_two := false
var hitstop := 0.0
var finishing := 0.0
var elapsed := 0.0
var bolts: Array = []
var exit_open := false
var safe_point := Vector2(110,FLOOR-4)
var rng := RandomNumberGenerator.new()

func world_point(pos: Vector2) -> Vector3:
	return Vector3(origin_x+pos.x/56.0,(FLOOR-pos.y)/56.0,lane_z)

func project_lane(pos: Vector3) -> Vector2:
	return Vector2((pos.x-origin_x)*56.0,FLOOR-pos.y*56.0)

func _ready() -> void:
	rng.seed = 7007
	lane_z=game.city.combat_depth
	hero.arena = self
	hero.reset_actions()
	if game.chapter=="boss":
		length = 1120
		origin_x += 2880.0/56.0
	if game.chapter=="boss":
		game.objective = "打断红光蓄力，击破机械螳螂"
		boss = spawn("mantis",783)
		game.record_checkpoint(0)
	else:
		wave_id = game.retry_at
		if wave_id==1:
			safe_point = Vector2(908,FLOOR-2)
		elif wave_id==2:
			safe_point = Vector2(2095,FLOOR-2)
		if wave_id>0 or game.mode=="transfer": hero.lane_pos = safe_point
		start_wave()
	if game.mode=="transfer" and game.chapter=="boss": hero.lane_pos=safe_point
	left_edge=minf(24.0,hero.lane_pos.x)
	hero.position.z=lane_z

func spawn(kind: String,x: float):
	var enemy = Enemy.new()
	enemy.arena = self
	enemy.kind = kind
	enemy.position = world_point(Vector2(x,FLOOR-2))
	add_child(enemy)
	enemies.append(enemy)
	return enemy

func start_wave() -> void:
	match wave_id:
		0:
			for x in [423,607,770]: spawn("merc",x)
			game.objective = "突破外围封锁 · 失控佣兵  0 / 3"
		1:
			for x in [1678,1792,1864,1997]: spawn("rat",x)
			game.objective = "越过断口，清除电缆鼠群  0 / 4"
		2:
			spawn("guard",2484)
			game.objective = "击破重装机甲，解除核心层封锁"

func on_ladder(pos: Vector2) -> bool:
	return game.chapter=="market" and absf(pos.x-LADDER_X)<31 and pos.y>=DECK_Y-12 and pos.y<=FLOOR+3

func walk_limit() -> float:
	if game.chapter=="boss": return length-28
	return [844.0,2070.0,length-27][wave_id]

func interact() -> void:
	if game.chapter=="market" and exit_open and hero.lane_pos.x>length-42:
		game.record_checkpoint(0)
		game.city.start_boss()

func command(key: int) -> void:
	if finishing>0: return
	if key==KEY_Q:
		support()
	else:
		hero.command(key)

func support() -> void:
	var kit = game.kit
	if kit.cooldown > 0 or kit.assist.is_empty(): return
	var spec: Dictionary = kit.ASSISTS[kit.assist]
	var targets: Array = []
	var closest = null
	var best := INF
	for enemy in enemies:
		var distance: float = hero.lane_pos.distance_to(enemy.lane_pos)
		if distance <= spec.range:
			targets.append(enemy)
			if distance < best:
				closest = enemy
				best = distance
	if targets.is_empty():
		game.notify("支援范围内没有目标")
		return
	if kit.assist == "haruka": targets = [closest]
	kit.cooldown = spec.cd
	effect(kit.assist, hero.lane_pos + Vector2(-hero.facing*55,0), hero.facing)
	game.sound({"ema":"jam","haruka":"cannon","luna":"luna"}[kit.assist])
	for target in targets:
		var center: Vector2 = target.lane_pos + Vector2(0,-45)
		match kit.assist:
			"ema": effect("overload",center,hero.facing)
			"haruka":
				target.shield = false
				effect("cannon",center,hero.facing)
			"luna": effect("beam",center,hero.facing)
		target.stagger(spec.stun)
		target.impact(spec.damage,"support")

func slash(pos: Vector2,face: int,combo: int) -> void:
	effect("slash%d"%combo,pos+Vector2(face*15,-46),face)
	game.sound(["blade","blade2","blade3"][combo])
	for e in enemies.duplicate():
		var ahead: float = (e.lane_pos.x-pos.x)*face
		if ahead>=-e.radius and ahead<=88+e.radius and absf(e.lane_pos.y-pos.y)<100:
			game.kit.cooldown = maxf(0, game.kit.cooldown - game.kit.BLADE_RECHARGE - (game.kit.MODULE_RECHARGE if game.kit.tuned else 0.0))
			game.sound("strike_heavy" if combo==2 else "strike")
			game.city.recoil=maxf(game.city.recoil,2.4 if combo==2 else 1.2)
			hitstop=maxf(hitstop,.055 if combo==2 else .029)
			e.impact([20,24,32][combo],"blade")
			effect("hurt",e.lane_pos+Vector2(0,-36),face)

func projectile(pos: Vector2,face: int,is_wave: bool) -> void:
	var tracer:=MeshInstance3D.new()
	var mesh:=QuadMesh.new()
	mesh.size=Vector2(.32,.22) if is_wave else Vector2(.39,.035)
	var mat:=StandardMaterial3D.new()
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color=Color("#fd606d") if is_wave else Color("#ffe895")
	mesh.material=mat
	tracer.mesh=mesh
	tracer.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tracer.position=world_point(pos)+Vector3(0,0,.12)
	add_child(tracer)
	bolts.append({"pos":pos,"dir":face,"life":2.0 if is_wave else .68,"wave":is_wave,"view":tracer})

func fire(pos: Vector2,face: int) -> void:
	projectile(pos,face,false)
	effect("muzzle",pos,face)
	game.city.recoil=maxf(game.city.recoil,.9)
	game.sound("pistol")

func wave(pos: Vector2,face: int) -> void:
	projectile(pos,face,true)
	effect("break",pos,face)


func heal_effect() -> void:
	effect("shield",hero.lane_pos+Vector2(0,-46),1)

func effect(kind: String,pos: Vector2,dir: int) -> void:
	var fx = FX.new()
	fx.kind = kind
	fx.dir = dir
	fx.game = game
	fx.position = world_point(pos)+Vector3(0,0,.09)
	add_child(fx)

func enemy_down(e) -> void:
	enemies.erase(e)
	effect("break",e.lane_pos+Vector2(0,-42),1)
	game.sound("hit")
	var receipt: String = game.kit.enemy_reward(e.kind)
	if e.kind == "guard" and game.kit.add_stock("med",1) > 0:
		receipt += "　·　急救针 +1"
	game.notify(receipt)
	if game.chapter == "boss":
		finishing = .65
		game.objective = "污染核心已击破"
		return
	defeated+=1
	if wave_id==0: game.objective = "突破外围封锁 · 失控佣兵  %d / 3"%defeated
	if wave_id==1: game.objective = "清除电缆鼠群  %d / 4"%defeated
	if not enemies.is_empty(): return
	if wave_id<2:
		wave_id+=1
		defeated=0
		safe_point = Vector2(908 if wave_id==1 else 2095,FLOOR-4)
		game.record_checkpoint(wave_id)
		start_wave()
		game.speak("rats" if wave_id==1 else "armor")
	else:
		exit_open = true
		game.objective = "穿过右侧卷帘门，进入黑市核心"

func enter_phase() -> void:
	if phase_two: return
	phase_two = true
	boss.stunned = 1.3
	game.objective = "机械螳螂过载 · 躲开突袭，抓住红光反制"
	game.speak("phase")

func fall_reset() -> void:
	hero.damage(12)
	hero.lane_pos = safe_point
	hero.velocity = Vector3.ZERO
	hero.climbing = false

func _physics_process(dt: float) -> void:
	if game.mode!="play": return
	elapsed += dt
	if hitstop > 0:
		hitstop = maxf(0, hitstop-dt)
		return
	if finishing>0:
		finishing -= dt
		if finishing<=0: game.speak("after")
	if finishing<=0 and game.mode=="play": tick_bolts(dt)
	update_hint()

func tick_bolts(dt: float) -> void:
	for i in range(bolts.size()-1,-1,-1):
		var b: Dictionary = bolts[i]
		var last: Vector2 = b.pos
		var next := last+Vector2(b.dir*(350 if b.wave else 920)*dt,0)
		b.life -= dt
		var consumed: bool = b.life<=0
		if b.wave:
			if absf(hero.lane_pos.x-next.x)<27 and absf(hero.lane_pos.y-next.y)<43:
				hero.damage(16)
				consumed=true
		else:
			var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(world_point(last),world_point(next),1))
			if not hit.is_empty():
				next=project_lane(hit.position)
				consumed=true
			var closest = null
			var best := INF
			for e in enemies:
				var center: Vector2 = e.lane_pos
				var height := 165.0 if e.kind=="mantis" else (65.0 if e.kind=="rat" else 110.0)
				var distance: float = (center.x-last.x)*b.dir
				if distance>=-e.radius and distance<=absf(next.x-last.x)+e.radius and last.y>=center.y-height and last.y<=center.y+3 and distance<best:
					closest=e
					best=distance
			if closest!=null:
				closest.impact(10,"shot")
				effect("hurt",Vector2(closest.lane_pos.x,last.y),b.dir)
				consumed=true
		b.view.position=world_point(next)+Vector3(0,0,.12)
		b.pos=next
		if consumed:
			b.view.queue_free()
			bolts.remove_at(i)

func update_hint() -> void:
	if finishing>0: game.hint = "污染核心已击破"
	elif game.chapter=="boss": game.hint = "红光时按 K 打断　·　失衡时双刀伤害提高"
	elif exit_open and hero.lane_pos.x>length-42: game.hint = "F  进入非法实验室"
	elif wave_id<2 and hero.lane_pos.x>walk_limit()-130:
		var closest = enemies[0]
		for enemy in enemies:
			if absf(enemy.lane_pos.x-hero.lane_pos.x)<absf(closest.lane_pos.x-hero.lane_pos.x):
				closest = enemy
		var side := "左侧" if closest.lane_pos.x<hero.lane_pos.x else "右侧"
		var target := "失控佣兵" if wave_id==0 else "电缆鼠"
		game.hint = "通道封锁  /  %s × %d    前往%s"%[target,enemies.size(),side]
	elif on_ladder(hero.lane_pos): game.hint = "W / S   攀爬检修梯"
	elif hero.lane_pos.x>1050 and hero.lane_pos.x<1420: game.hint = "空格起跳  →  空中 Shift 冲过断口"
	elif wave_id==0: game.hint = "J 双刀连段   ·   K 手枪可打断红光蓄力"
	elif wave_id==2 and not exit_open:
		game.hint = "持续攻击削盾　·　红光反制可直接破盾" if enemies[0].shield else "护盾已破　·　接近后连续按 J"
	else: game.hint = ""



