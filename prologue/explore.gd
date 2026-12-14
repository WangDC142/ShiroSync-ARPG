extends Node3D

const STATION = preload("res://prologue/station.tscn")
const DISTRICT = preload("res://prologue/district.tscn")
const STREET_ART = preload("res://prologue/street_art.tscn")
const AFTERMATH = preload("res://prologue/aftermath_set.tscn")
const FONT = preload("res://prologue/type/cjk.ttf")
const SPEAKERS = {"leo":"雷欧","haruka":"悠","ema":"绘茉","luna":"露娜","officer":"军需官"}
var game
var set_piece: Node3D
var facade: Node3D
var body := CharacterBody3D.new()
var player := Sprite3D.new()
var foot_shadow: MeshInstance3D
var camera: Camera3D
var returning := false
var markers: Dictionary = {}
var crew: Dictionary = {}
var near := ""
var facing := "front"
var flip := false
var steps := 0.0
var depth := 0.0
var target_x := 0.0

func _ready() -> void:
	match game.chapter:
		"station":
			set_piece = STATION.instantiate()
			add_child(set_piece)
			camera = set_piece.get_node("Camera")
			actor("leo",Vector3(.04,0,-1.37))
			actor("ema",Vector3(-2.05,0,-1.60))
			actor("haruka",Vector3(1.77,0,-.41),true)
			actor("luna",Vector3(-3.03,0,-1.84))
			actor("officer",Vector3(3.30,0,-.75),true)
			point("supply","军需补给",Vector3(3.0,0,-.34),1.56)
			point("notice","隔离公告",Vector3(-1.97,0,-1.71),1.35)
			point("door","前往中横街",Vector3(-4.05,0,-2.0),1.40)
			place_sign("外勤科   /   07",Vector3(.10,2.95,-3.54),.0043,Color("#ffcf87"))
			place_sign("隔 离 通 告",Vector3(-2.06,2.48,-2.66),.0037,Color("#86eae6"))
			body.position = Vector3(-3.93,.04,-1.7) if returning else Vector3(-.7,.04,.63)
		"street":
			set_piece = DISTRICT.instantiate()
			add_child(set_piece)
			camera = set_piece.get_node("Camera")
			facade = STREET_ART.instantiate()
			add_child(facade)
			point("cache","市政封签箱",Vector3(0,0.19,-1.85),1.55)
			var cache := CSGBox3D.new()
			cache.size = Vector3(.88,.54,.58)
			cache.use_collision = true
			cache.position = Vector3(0,.46,-2.3)
			cache.material = preload("res://assets/hub_dispatch_room/crate_finish.tres")
			add_child(cache)
			place_sign("封签 07",Vector3(0,.53,-1.975),.0028,Color("#ffcf76"))
			point("station","返回治安局",Vector3(-5.35,.974,-6.28),1.55,Vector3(0,-.784,3.03))
			point("lift","乘梯前往第七街区",Vector3(5.50,.19,-5.43),1.80,Vector3(0,0,2.83))
			body.position = Vector3(-5.35,.99,-6.05)
			actor("officer",Vector3(3.58,.19,-3.45))
		"aftermath":
			set_piece = AFTERMATH.instantiate()
			add_child(set_piece)
			camera = Camera3D.new()
			add_child(camera)
			camera.current = true
			camera.fov = 41
			slab(Vector3(0,-.23,0),Vector3(14,.46,8))
			for coord in [-7,7]: slab(Vector3(coord,1.5,0),Vector3(.4,3,8))
			for coord in [-3.1,3.5]: slab(Vector3(0,1.5,coord),Vector3(14,3,.4))
			slab(Vector3(.45,.43,-1.55),Vector3(2.3,.86,1))
			var light := DirectionalLight3D.new()
			light.rotation_degrees = Vector3(-48,-20,0)
			light.light_color = Color("#b0cde2")
			light.light_energy = 1.15
			add_child(light)
			actor(game.kit.assist,Vector3(2.5,0,-1.4),true)
			actor("leo",Vector3(1.55,0,-.76),true)
			point("chip","回收黑色芯片",Vector3(.45,0,-.58),1.5)
			body.position = Vector3(-1.78,.05,1.22)
	add_child(body)
	body.collision_layer = 2
	body.collision_mask = 1
	body.floor_snap_length = .35
	var capsule := CapsuleShape3D.new()
	capsule.radius = .27
	capsule.height = 1.65
	var shape := CollisionShape3D.new()
	shape.shape = capsule
	shape.position.y = .825
	body.add_child(shape)
	body.add_child(player)
	configure_sprite(player)
	foot_shadow = shadow(body)
	show_pose("front",false)
	depth = body.position.z
	target_x = body.position.x
	place_camera(1.0)
	refresh_marker()

func configure_sprite(s: Sprite3D) -> void:
	s.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	s.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	s.pixel_size = .0183
	s.shaded = false

func actor(id: String, feet: Vector3, mirror := false) -> void:
	var stand := Node3D.new()
	add_child(stand)
	stand.position = feet
	var s := Sprite3D.new()
	configure_sprite(s)
	stand.add_child(s)
	s.texture = game.art[id]
	s.position.y = s.texture.get_height()*s.pixel_size*.5
	s.flip_h = mirror
	s.modulate = Color("#e6e4e9") if game.chapter=="aftermath" else Color("#f5e9d9")
	crew[id] = s
	shadow(stand)

func shadow(parent: Node3D) -> MeshInstance3D:
	var mesh := PlaneMesh.new()
	mesh.size = Vector2(.78,.44)
	var material := ShaderMaterial.new()
	material.shader = preload("res://assets/shared_scene/contact_shadow.gdshader")
	mesh.material = material
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.position.y = .025
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(m)
	return m

func slab(pos: Vector3, dims: Vector3) -> void:
	var wall := StaticBody3D.new()
	add_child(wall)
	wall.position = pos
	var shape := BoxShape3D.new()
	shape.size = dims
	var hit := CollisionShape3D.new()
	hit.shape = shape
	wall.add_child(hit)

func place_sign(txt: String, pos: Vector3, unit: float, color: Color) -> Label3D:
	var label := Label3D.new()
	label.text = txt
	label.font = FONT
	label.font_size = 48
	label.pixel_size = unit
	label.outline_size = 8
	label.modulate = color
	label.position = pos
	add_child(label)
	return label

func point(id: String, title: String, pos: Vector3, radius: float, approach := Vector3.ZERO) -> void:
	var tag := place_sign("◇  "+title,pos+Vector3(0,2.18,0),.0036,Color("#95fff1"))
	markers[id] = [pos,title,radius,tag,approach]

func refresh_marker() -> void:
	near = ""
	var best := INF
	for id in markers:
		var m: Array = markers[id]
		var closest: Vector3 = m[0]
		if m[4] != Vector3.ZERO:
			closest = Geometry3D.get_closest_point_to_segment(body.position,m[0],m[0]+m[4])
		var dist := body.position.distance_to(closest)
		if dist < m[2] and dist < best:
			near = id
			best = dist
	for id in markers:
		markers[id][3].visible = game.mode=="play" and (id==near or id in ["supply","door","lift","chip"])
	game.hint = "F   "+str(markers[near][1]) if near!="" else ""

func interact() -> void:
	match near:
		"supply":
			if game.supplied: game.open_requisition()
			else: game.speak("supply")
		"cache": game.notify(game.kit.open_cache())
		"notice": game.speak("notice")
		"door":
			if game.supplied and not game.kit.assist.is_empty():
				game.kit.locked = true
				game.travel("street")
			else: game.objective = "先找军需官领取配给并选择一名支援"
		"lift": game.speak("lift")
		"station": game.travel("station")
		"chip":
			game.kit.chip = true
			game.speak("evidence")

func show_pose(id: String, mirrored: bool) -> void:
	player.texture = game.art[id]
	player.flip_h = mirrored
	player.position.y = player.texture.get_height()*player.pixel_size*.5

func _physics_process(dt: float) -> void:
	var move := Vector2.ZERO
	if game.mode=="play":
		move = Vector2(game.axis("left","right"),game.axis("up","down")).limit_length()
	body.velocity.x = move.x*4.0
	body.velocity.z = move.y*4.0
	body.velocity.y -= 20.0*dt
	body.move_and_slide()
	if game.chapter=="street" and body.is_on_floor():
		var up := body.get_floor_normal()
		foot_shadow.basis = Basis.looking_at(Vector3.FORWARD.slide(up).normalized(), up)
	if move != Vector2.ZERO:
		steps += dt*8.4
		if absf(move.x)>=absf(move.y):
			facing = "side"
			flip = move.x<0
			show_pose(["run0","run1","run2","run3"][int(steps)%4],flip)
		else:
			facing = "back" if move.y<0 else "front"
			flip = false
			show_pose(facing+str([0,1,2,1][int(steps)%4]),false)
	else:
		show_pose(facing,flip)
		player.rotation.z = 0
	refresh_marker()
	place_camera(dt)
	var active: String = game.current_line()[0] if game.mode=="dialogue" else ""
	for id in crew:
		var person: Sprite3D = crew[id]
		var drift := sin(float(game.clock)*2.7+person.get_index()+person.get_parent().position.x)
		var speaking: bool = active==SPEAKERS[id]
		person.position.y = person.texture.get_height()*person.pixel_size*.5+drift*(.026 if speaking else .008)
		person.rotation.z = -.067 if id=="luna" and not speaking else drift*(.018 if speaking else .004)

func place_camera(dt: float) -> void:
	var focus: Vector3
	if game.chapter=="street":
		depth = lerpf(depth,body.position.z-.2,1-exp(-7.0*dt))
		focus = Vector3(body.position.x,1.68,depth)
		camera.position = focus+Vector3(0,1.18,7.08)
		# Cut foreground district geometry away while crossing the transverse streets.
		for mass in set_piece.get_node("BuildingMasses").get_children():
			mass.visible = mass.position.z < body.position.z + 1 or mass.position.z > camera.position.z+3.3
		for block_name in ["Bureau","Lift","Depot","Office"]:
			var block: Node3D = facade.get_node(block_name)
			var rear_z := block.position.z - float(block.get_meta("cutaway_depth",3.3))
			var entry_depth := float(block.get_meta("entry_depth",1.0))
			block.visible = block.position.z-entry_depth < body.position.z or rear_z > camera.position.z
	else:
		target_x = lerpf(target_x,clampf(body.position.x*.55,-2.0,2.0),1-exp(-5.5*dt))
		focus = Vector3(target_x,1.62,clampf(body.position.z*.16,-.45,.40))
		camera.position = focus+Vector3(0,1.1,7.5)
	camera.look_at(focus)


