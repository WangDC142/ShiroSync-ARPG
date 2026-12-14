extends Control

const STREET_CAMERA_OFFSET := Vector3(0, 1.68, 6.20)
const BUREAU_CAMERA_OFFSET := Vector3(0, 1.93, 5.90)
const STREET_PITCH := -4.0
const BUREAU_PITCH := -6.0
const Fighter = preload("res://prologue/fighter.gd")
const Battle = preload("res://prologue/combat.gd")
const WALK = preload("res://initial_quarters/quarters.gd").WALK
const POINTS = {
	"door":[Vector2(0,.96),1.18,"F　开启舱门"],
	"terminal":[Vector2(-3.16,-1.56),1.1,"F　查询库存"],
	"desk":[Vector2(5.97,-1.12),1.15,"F　查看个人终端"],
	"bed":[Vector2(3.33,-.79),.96,"F　查看床侧面板"],
	"lift":[Vector2(13.67,-9.65),.93,"F　运行升降梯"],
	"brief":[Vector2.ZERO,1.24,"F　与雷欧交谈"],
	"supply":[Vector2.ZERO,1.3,"F　军需整备"],
	"notice":[Vector2.ZERO,1.18,"F　查阅隔离公告"],
	"cache":[Vector2(10.7,-4.13),1.26,"F　打开封签箱"],
	"market":[Vector2(19.93,-2.1),1.35,"F　进入黑市封锁线"],
	"chip":[Vector2(80.49,-3.49),1.45,"F　回收黑色芯片"]
}
var game
var hero
var director
var combat_depth := -2.1
var focus := ""
var facing := "front"
var stride := 0.0
var step_time := 0.0
var door_open := false
var cabin := false
var room_progress := 0.0
var lift_time := -1.0
var lift_from := 6.0
var lift_seat := Vector3.ZERO
var location := ""
var pedestrians: Array[Sprite3D] = []
var sightlines: Array = []
var team := {}
var field_leo: Sprite3D
var recoil := 0.0
var camera_initialized := false
var cutaway: Array[Node3D] = []
const INTERIOR_LAYER := 13
@onready var entrance := $View/Block/Bureau/Entrance
@onready var bureau := $View/Block/Bureau/Interior
var station_people: Dictionary = {}
@onready var interior_view: SubViewport = $View/InteriorView
@onready var interior_camera: Camera3D = $View/InteriorView/Camera
@onready var interior_frame: TextureRect = $InteriorFrame
@onready var cam: Camera3D = $View/Camera
@onready var street_camera_mask := cam.cull_mask
@onready var quarters := $View/Quarters
@onready var block := $View/Block
@onready var traffic := $View/Block/Street/Traffic
@onready var cab: Node3D = $View/Block/Lift
@onready var door: Node3D = $View/Quarters/SlidingDoor

func _ready() -> void:
	var end_wall: Node3D = quarters.get_node("Envelope/EndWall2")
	end_wall.scale.z = 2.53
	end_wall.position.z = -1.30
	var boundary: Node3D = quarters.get_node("Envelope/EndLimit2")
	boundary.scale.z = 2.53/5.1
	boundary.position.z = -1.30
	hero = Fighter.new()
	hero.game = game
	hero.position = Vector3(-2.63,6.035,.38)
	$View.add_child(hero)
	var shadow := MeshInstance3D.new()
	var ellipse := PlaneMesh.new()
	ellipse.size = Vector2(.59,.31)
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://assets/shared_scene/contact_shadow.gdshader")
	ellipse.material = mat
	shadow.mesh = ellipse
	shadow.position.y = .031
	shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hero.add_child(shadow)
	station_people["leo"] = person("leo",bureau.get_node("F1_Lobby/Leo").global_position)
	station_people["officer"] = person("officer",bureau.to_global(Vector3(16.42,0,13.2)))
	for id: String in ["ema","haruka","luna"]:
		var feet:Vector3={"ema":Vector3(19.5,0,1.9),"haruka":Vector3(22.7,0,13.5),"luna":Vector3(16.95,0,1.87)}[id]
		var sprite:=person(id,bureau.to_global(feet))
		station_people[id] = sprite
		sprite.set_meta("station_position",sprite.position)
		team[id]=sprite
	mark_interior(block.get_node("Bureau"))
	mark_interior(hero)
	for actor in $View.get_children():
		if actor is Sprite3D:
			mark_interior(actor)
	field_leo=person("leo",Vector3(81.82,0,-3.68))
	field_leo.hide()
	var evidence := person("chip",Vector3(80.49,.25,-3.58),.0038)
	evidence.name = "Evidence"
	evidence.hide()
	for n: Node3D in block.get_node("Street").get_children():
		if n is VisualInstance3D and n.position.z < -5.8 and n.position.x<19: cutaway.append(n)
		elif str(n.name).begins_with("Shop") and n.position.x<19: cutaway.append(n)
	for n: Node3D in block.get_node("Street").get_children():
		var name_text:=str(n.name)
		if name_text.begins_with("Pedestrian"):
			n.set_meta("sidewalk_x",n.position.x)
			pedestrians.append(n)
		if name_text.begins_with("Maple") or name_text.begins_with("TrussColumn") or name_text.begins_with("Gusset") or name_text.begins_with("Pedestrian"):
			sightlines.append([n,1.2 if name_text.begins_with("Maple") else .37,[n]])
	for car: Node3D in traffic.get_children():
		var bounds: AABB = traffic.bounds_by_car[car]
		sightlines.append([car, bounds.size.x * 0.5, car.find_children("*", "GeometryInstance3D", true, false)])
	block.get_node("ServiceLane/EvidenceGate").hide()
	block.get_node("ServiceLane/EvidenceGate/ShutterCollision/Shape").disabled=true
	set_location("quarters")
	update_camera(1.0)

func mark_interior(node: Node) -> void:
	if node.is_in_group("bureau_frontage"):
		return
	if node is VisualInstance3D:
		node.set_layer_mask_value(INTERIOR_LAYER, true)
	for child in node.get_children():
		mark_interior(child)

func person(id: String, feet: Vector3, scale_px := .0152) -> Sprite3D:
	var s := Sprite3D.new()
	s.texture = game.icons[id] if game.icons.has(id) else game.art[id]
	s.pixel_size = scale_px
	s.position = feet+Vector3.UP*s.texture.get_height()*scale_px*.50
	s.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	s.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	$View.add_child(s)
	return s

func set_location(id: String) -> void:
	if id == location: return
	location = id
	hero.collision_mask = 4 if id == "station" else 1
	game.chapter = id
	var upper := id in ["quarters","hall"]
	quarters.visible = upper
	block.get_node("UpperHall").visible = upper
	block.get_node("Dusk").visible = not upper
	block.get_node("Street").visible = not upper
	traffic.visible = id in ["lobby", "street", "station"]
	block.get_node("Bureau").visible = not upper
	for n in cutaway: n.visible = id != "lobby"
	match id:
		"quarters": game.objective = "穿过生活舱，前往东侧住区走廊"
		"hall": game.objective = "沿走廊向里，在尽头右转乘升降梯"
		"lobby": game.objective = "走出梯厅，沿街向西前往治安局"
		"street": game.objective = "向西进入治安局分部" if not game.briefing_complete else ("向东前往黑市封锁线" if not game.kit.assist.is_empty() else "在分部向军需官报到")
		"station": game.objective = "向雷欧报到" if not game.briefing_complete else "到军需柜台确认支援，再从正门出发"
		"aftermath": game.objective = "调查培养舱前的黑色芯片"

func _physics_process(dt: float) -> void:
	if lift_time >= 0:
		ride_lift(dt)
	elif game.mode=="play" and hero.arena==null and not bureau.riding:
		var move := Input.get_vector("pro_left","pro_right","pro_up","pro_down")
		hero.velocity = Vector3(move.x*3.55,hero.velocity.y-18*dt,move.y*3.55)
		hero.move_and_slide()
		var pos: Vector3 = hero.position
		if pos.y>4.9:
			set_location("quarters" if pos.x<8.1 else "hall")
			if location=="hall" and pos.x>12.45:
				hero.position.z = minf(pos.z,-8.58)
		else:
			if location!="aftermath":
				if entrance.contains_feet(pos) and (location == "station" or entrance.at_threshold(pos)):
					set_location("station")
				elif pos.z < -4.99 and pos.x>12.2 and pos.x<15.1: set_location("lobby")
				else: set_location("street")
				if location != "station": hero.position.x = minf(hero.position.x,20.02)
				if location=="lobby" and pos.z < -8.32 and cab.position.y>1: hero.position.z=-8.32
				if location=="lobby" and pos.z < -8.33: hero.position.x=maxf(pos.x,12.67)
		if not move.is_zero_approx():
			if absf(move.x)>=absf(move.y):
				facing="side"
				hero.facing=1 if move.x>0 else -1
			else: facing="back" if move.y<0 else "front"
			stride+=dt*9
			step_time-=dt
			if step_time<=0 and hero.is_on_floor():
				game.sound("step")
				step_time=.36
			hero.pose(WALK[facing][int(stride)%4])
		else: hero.pose(facing)
		hero.sprite.flip_h = facing=="side" and hero.facing<0
		update_focus()
		if Vector2(pos.x,pos.z).distance_to(POINTS.door[0])>1.65: door_open=false
		door.position.z=move_toward(door.position.z,-.96 if door_open else .96,4.5*dt)
	var was_riding: bool = bureau.riding
	if game.mode in ["play","riding"]:
		bureau.tick(dt, hero, location == "station")
	if was_riding and not bureau.riding:
		game.mode = "play"
		game.sound("chime")
		update_focus()
	entrance.update_passage(hero.global_position, dt)
	if traffic.visible and game.mode in ["play", "riding"]:
		traffic.advance(dt, hero.global_position)
	update_camera(dt)
	if location in ["street","market","boss","aftermath"]: update_street()

func update_street() -> void:
	for i in pedestrians.size():
		var person_sprite:=pedestrians[i]
		var travel:float=game.clock*(.27+.03*i)+2.1*i
		var sidewalk_x:float=person_sprite.get_meta("sidewalk_x")
		person_sprite.position.x=sidewalk_x+.70*sin(travel)
		person_sprite.flip_h=cos(travel)<0
	var feet:Vector3=hero.position
	for item in sightlines:
		var piece:Node3D=item[0]
		if not piece.is_visible_in_tree(): continue
		var p:=piece.global_position
		var concealed:=false
		if p.z>feet.z+.2 and p.z<cam.position.z and cam.position.z>feet.z:
			var ray_x:=lerpf(feet.x,cam.position.x,(p.z-feet.z)/(cam.position.z-feet.z))
			concealed=absf(ray_x-p.x)<item[1]
		for mesh:GeometryInstance3D in item[2]:
			mesh.transparency=move_toward(mesh.transparency,.75 if concealed else 0.0,.12)

func update_focus() -> void:
	focus = ""
	var pos := Vector2(hero.position.x,hero.position.z)
	var ids: Array = {"quarters":["door","terminal","desk","bed"],"hall":["lift"],"lobby":["lift"],"station":["brief","supply","notice"],"street":["cache","market"],"aftermath":["chip"]}[location]
	var best := INF
	for id: String in ids:
		if id=="market" and absf(pos.y-POINTS.market[0].y)>.62: continue
		var point: Vector2 = POINTS[id][0]
		if location == "station":
			if hero.position.y > 1: continue
			var anchor: Node3D = bureau.get_node({"brief":"F1_Lobby/Leo","notice":"F1_Lobby/Notice","supply":"F1_Supply/Supply"}[id])
			point = Vector2(anchor.global_position.x, anchor.global_position.z)
		var distance: float = pos.distance_to(point)
		if distance < POINTS[id][1] and distance < best:
			focus=id
			best=distance
	game.hint = "" if focus.is_empty() else POINTS[focus][2]

	if location == "station":
		var lift_prompt: String = bureau.lift_hint(bureau.to_local(hero.global_position))
		if not lift_prompt.is_empty():
			focus = "bureau_lift"
			game.hint = lift_prompt

func interact() -> void:
	if lift_time>=0: return
	update_focus()
	match focus:
		"bureau_lift":
			bureau.start_ride(hero)
			game.mode = "riding"
			game.hint = "分部电梯运行中"
			game.sound("lift")
		"door":
			door_open=true
			game.sound("door")
		"terminal": game.notify("库存终端　·　工具箱与旅行箱均已登记")
		"desk": game.notify("个人终端　·　今日勤务已排班")
		"bed": game.notify("休眠舱处于待机状态")
		"lift":
			lift_from=cab.position.y
			lift_seat=hero.position-cab.position
			lift_time=0
			game.mode="riding"
			game.hint="升降梯运行中"
			game.sound("lift")
		"brief": game.speak("brief")
		"supply":
			if not game.briefing_complete: game.notify("先到雷欧处听取简报")
			elif not game.supplied: game.speak("supply")
			else: game.open_requisition()
		"notice": game.speak("notice")
		"cache": game.notify(game.kit.open_cache())
		"market":
			if not game.briefing_complete or game.kit.assist.is_empty():
				game.notify("封锁线未放行　·　先到分部确认出勤支援")
			else:
				combat_depth=hero.position.z
				game.kit.locked=true
				game.record_checkpoint(0)
				begin_battle("market")
				game.speak("market")
		"chip":
			game.kit.chip=true
			$View/Evidence.hide()
			game.speak("evidence")

func ride_lift(dt: float) -> void:
	lift_time = minf(1.0,lift_time+dt/2.4)
	var motion:=smoothstep(.12,.85,lift_time)
	cab.position.y=lerpf(lift_from,6.0-lift_from,motion)
	var closing:=smoothstep(0,.12,lift_time)
	var opening:=smoothstep(.85,1,lift_time)
	var side_open:=1.0-closing if lift_from>1 else opening
	var exit_open:=opening if lift_from>1 else 1.0-closing
	for i in 2:
		var signum:=float(i*2-1)
		cab.get_node(["BoardingLeaf","BoardingLeaf2"][i]).position.z=signum*(.62+side_open*1.28)
		cab.get_node(["ExitLeaf","ExitLeaf2"][i]).position.x=signum*(.62+exit_open*1.28)
	cab.get_node("Sign").text="07   /   ↑" if cab.position.y>3 else "01   /   ↓"
	hero.position = cab.position+lift_seat
	hero.velocity=Vector3.ZERO
	if lift_time>=.48:
		set_location("lobby" if lift_from>1 else "hall")
	if lift_time>=1:
		lift_time=-1
		game.mode="play"
		game.sound("chime")
		update_focus()

func clear_battle() -> void:
	if director!=null:
		hero.arena=null
		$View.remove_child(director)
		director.queue_free()
		director=null
		hero.reset_actions()
	game.stage=self
	recoil=0

func begin_battle(id: String) -> void:
	clear_battle()
	set_location(id)
	director=Battle.new()
	director.game=game
	director.hero=hero
	game.stage=director
	$View.add_child(director)

func start_boss() -> void:
	begin_battle("boss")
	game.speak("crisis")

func aftermath() -> void:
	clear_battle()
	set_location("aftermath")
	hero.position.x=maxf(hero.position.x,71.55)
	$View/Evidence.show()
	field_leo.show()
	var ally:Sprite3D=team[game.kit.assist]
	ally.position=Vector3(79.1,ally.position.y,-3.80)
	block.get_node("ServiceLane/EvidenceGate").show()
	block.get_node("ServiceLane/EvidenceGate/ShutterCollision/Shape").disabled=false
	game.speak("ending")

func return_station() -> void:
	clear_battle()
	block.get_node("ServiceLane/EvidenceGate").hide()
	block.get_node("ServiceLane/EvidenceGate/ShutterCollision/Shape").disabled=true
	field_leo.hide()
	for ally:Sprite3D in team.values(): ally.position=ally.get_meta("station_position")
	hero.position=bureau.to_global(Vector3(4.5,.035,13.9))
	facing="back"
	set_location("station")
	game.briefing_complete=true

func update_camera(dt: float) -> void:
	var p: Vector3 = hero.position
	var target: Vector3
	var pitch: float
	var fov := 46.0
	var crop := Vector2.ZERO
	var frame: AtlasTexture = $Frame.texture
	var view_size := Vector2($View.size)
	var margin := (view_size - frame.region.size) * .5
	var pixels_per_unit := frame.region.size.y / 270.0
	match location:
		"quarters":
			if p.x>.11: cabin=true
			elif p.x<-.11: cabin=false
			room_progress=move_toward(room_progress,float(cabin),dt/.70)
			var w := smoothstep(0,1,room_progress)
			target=Vector3(-2.70,7.42,4.56).lerp(Vector3(3.74,7.42,5.22),w)
			pitch=-1.8
			fov=lerpf(45,47,w)
		"hall":
			target=Vector3(clampf(p.x,9.1,13.7),p.y+1.72,p.z+4.2)
			pitch=-6.0
		"lobby":
			target=Vector3(p.x,p.y+1.68,p.z+4.85)
			pitch=-5.0
		"station":
			var zoom: float = entrance.camera_mix
			target = p + STREET_CAMERA_OFFSET.lerp(BUREAU_CAMERA_OFFSET, zoom)
			var local_feet: Vector3 = bureau.to_local(p)
			var section: String = bureau.room_at(local_feet)
			if section in ["supply","dispatch","upper"]:
				var middle_x: float = {"supply":21.0,"dispatch":20.5,"upper":20.5}[section]
				target.x += clampf((middle_x-local_feet.x)*.55,-1.7,1.7)
				target.y += .12
				target.z += 1.1
			pitch = lerpf(STREET_PITCH, BUREAU_PITCH, zoom)
			fov = lerpf(51.0, 44.5, zoom)
		"market","boss":
			target=Vector3(p.x+.98,1.56+maxf(0,p.y-1.15)*.64,combat_depth+6.9)
			pitch=0.0
			fov=48
		_:
			target=p+STREET_CAMERA_OFFSET
			pitch=STREET_PITCH
			fov=51
	var weight := 1.0-exp(-8.0*dt) if camera_initialized else 1.0
	cam.position=cam.position.lerp(target,weight)
	if cam.position.distance_squared_to(target)<.000001: cam.position=target
	cam.rotation.x=lerpf(cam.rotation.x,deg_to_rad(pitch),weight)
	var desired_fov := rad_to_deg(2.0*atan(tan(deg_to_rad(fov)*.5)*view_size.y/frame.region.size.y))
	cam.fov=lerpf(cam.fov,desired_fov,weight)
	camera_initialized=true
	if location=="quarters":
		var feet := cam.unproject_position(p)-margin
		crop=(feet-feet.clamp(Vector2(98,108)*pixels_per_unit,Vector2(382,239)*pixels_per_unit)).clamp(-margin,margin)
	if recoil>0 and director!=null:
		recoil=maxf(0.0,recoil-dt*15.0)
		crop+=Vector2(sin(recoil*9.0),cos(recoil*13.0)*.56)*recoil*pixels_per_unit
	frame.region.position=(margin+crop).round()
	bureau.present(p, cam.global_position, location == "station")
	var room: String = bureau.room_at(bureau.to_local(p))
	for id: String in station_people:
		var actor: Sprite3D = station_people[id]
		if location == "aftermath" and id == game.kit.assist:
			actor.show()
		else:
			var actor_room: String = {"leo":"hall","officer":"supply","ema":"dispatch","haruka":"supply","luna":"dispatch"}[id]
			actor.visible = (location == "station" and room == actor_room) or (location == "street" and id == "leo")
	update_interior_view(entrance.exterior_fade if location == "station" else 0.0)

func update_interior_view(fade: float) -> void:
	# Blend two depth-tested views. Overlapping walls fade as one opaque facade.
	var blending := fade > 0.0 and fade < 1.0
	cam.cull_mask = interior_camera.cull_mask if fade >= 1.0 else street_camera_mask
	interior_frame.visible = blending
	interior_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS if blending else SubViewport.UPDATE_DISABLED
	if blending:
		interior_camera.global_transform = cam.global_transform
		interior_camera.fov = cam.fov
		interior_frame.texture.region.position = $Frame.texture.region.position
		interior_frame.set_instance_shader_parameter("opacity", fade)
