extends SceneTree

# Load the same ten district assemblies as the story. Rendering checks run in a
# normal display process. The geometric and input checks also run headless.
const GROUPS={
	"home":["Recess","Bedframe","Matuan","WindowGarden","DualCRT","PersonalEffects","DeskChair","HighTops"],
	"street":["Kitchen","Condensers","Counter","Service","Noren","Lanterns","Curb","Stool3","AccessReaders","SalvageTV","Drinks","Simulators","Glazing","Balcony"],
	"office":["Walls","CorkBoard","PinnedMaps","NightOperator","Holograph","Equipment","Quartermaster"],
	"laundry":["EveningPlaster","Lace","Washer1","Porthole2","Washer3","LaundrySeat","WaitingBench","Scarf","Baskets","Radio","Keepsakes"],
	"return":["Kitchen","Curb","Stool1","Stool2","Stool3","Lanterns","Gardens"],
	"platform":["Pier","SignalGear","PierClock","WaitingBay","HotlinePlinth","ServiceBay"],
	"roof":["RoofDeck","Gantry","Broadcast","EdgeLights"],
	"market":["PumpingHall","ThreeFeeders","MonitorBank","SafetyRail","SalvageLine"],
	"shaft":["Pit","TurbineCases","Outflow","Maintenance"],
	"core":["TankHall","Coolant","SuspensionGlass","TankFoot","IncidentDesks"]
}
var g
var checks:=0
var errors:=0
var groups:=0
var walks:=0
var farthest:=0.
var stage
var rendering:=false

func _initialize()->void:
	if not OS.get_cmdline_user_args().has("--last-call-test") or not OS.is_debug_build():
		quit(2)
		return
	rendering=DisplayServer.get_name()!="headless"
	call_deferred("start")

func expect(ok:bool,label:String)->void:
	checks+=1
	if not ok:
		errors+=1
		if errors<=12:push_error("FAILED "+label)

func enter(id:String)->void:
	g.v.flags={"call":true,"brief":true,"delivery":true,"mantis":true,"ambush":true}
	g.v.room=id
	g.v.fight=""
	g.v.pos=Vector2(6.52,2.77)
	g.change("play")
	stage.load_room(g)
	g.show_intro=0.
	stage.update_camera(0.,true)

func assemble(id:String)->void:
	var host=stage.decor.life
	var found:Dictionary={}
	var count=0
	expect(host.rooms.size()==(2 if id=="street" else 1),id+" assembly count")
	for room in host.rooms:
		expect(room.levels.has(0) and room.levels.size()>=4,id+" backing plus separated planes")
		for name_key in room.keys:
			found[name_key]=room.keys[name_key]
			count+=1
			expect(room.keys[name_key].is_inside_tree(),id+" "+name_key+" installed")
	for key in GROUPS[id]:
		expect(found.has(key),id+" "+key)
	for step in [0,1,2,3,4,5,0,5]:
		host.inspect_depth(step)
		for room in host.rooms:
			for layer in room.levels:
				expect(room.levels[layer].visible==(layer<=step),id+" show/hide "+str(layer))
			for item in room.outer:
				expect(item[0].visible==(item[1]<=step),id+" external moving part")
	for key in found:expect(found[key].is_visible_in_tree(),id+" restored "+key)
	groups+=count
	print("  ",id," ",count," groups on ",host.rooms.size()," assemblies")
	if id=="street" or id=="return":supper(host,id)
	if id=="street":pod(host)
	if id=="laundry":
		var leaf=host.entries.leave
		var fixed=leaf.perron.get_node("Balcony").global_transform
		var glass=leaf.leaves[0][0]
		var shut=glass.global_transform
		leaf.set_open(.71,true)
		expect(shut!=glass.global_transform and fixed==leaf.perron.get_node("Balcony").global_transform,"fixed landing behind moving glass")
		expect(host.skyline.has_node("WesternBank"),"west skyline behind high window")
		leaf.set_open(0.,true)
		expect(leaf.leaves[0][0].global_transform.is_equal_approx(shut),"balcony closes")
		expect(host.stuff.roots.size()==3,"three independent washer drums")
		for i in 3:
			var z:float=host.stuff.roots[i].position.z
			var shield=found["Porthole%d"%(i+1)].get_node("ConvexGlass")
			expect(shield.position.z>z+.06,"convex cover in front of rotor")
	if id=="shaft":
		var rotors=host.rooms[0].rotation_nodes
		var driven=0
		for rotor in rotors:
			if absf(rotor[1])>.01:driven+=1
		expect(driven==2,"two driven impellers")
	if id=="core":expect(host.rooms[0].bubbles.size()==24,"eight independent coolant columns")

func supper(host,id:String)->void:
	var room=host.rooms[0]
	var assemblies=room.keys
	var kitchen:float=assemblies.Kitchen.get_node("JoineryFaces").get_aabb().position.z
	var lip:float=assemblies.Counter.get_node("JoineryFaces").get_aabb().end.z
	var stool:float=assemblies.Stool3.get_node("Stool").global_position.z
	var lantern:float=assemblies.Lanterns.get_child(0).global_position.z
	expect(kitchen< -1.2 and lip>.55 and lantern>1. and stool>1.25 and stool-lip>.65,"independent wall, counter, lamps and stool")
	expect(assemblies.Stool1.get_node("Stool").position.z!=assemblies.Stool2.get_node("Stool").position.z,"seats have separate bases")
	expect(assemblies.Curb.has_node("Can") and assemblies.Curb.has_node("Crate"),"curb cutouts")
	expect(assemblies.Service.has_node("Soup") and assemblies.Service.has_node("China") and assemblies.Service.has_node("Noodles"),"independent tableware")
	expect(assemblies.Service.get_node("Soup").position.z<assemblies.Service.get_node("Noodles").position.z-.3,"two rows of dishes")
	expect(room.motions.size()==14 and host.stuff.ventilators.size()>=4,"lantern hooks, fabric and fans")
	var hole=host.cuts["daybreak" if id=="return" else "avenue"]
	for xy in [Vector2i(516,562),Vector2i(385,558),Vector2i(778,509),Vector2i(492,262),Vector2i(967,503)]:
		expect(hole.get_pixelv(xy).r>.5,"no baked fixture at "+str(xy))
	var entry=host.entries.office
	var reception=entry.perron.get_node("Reception")
	var screen=reception.get_node("WestScreen")
	var screen_pos=screen.global_position
	var door=entry.leaves[0][0]
	var start=door.position
	var w:float=door.mesh.size.x
	for v in [.2,.6,.8,1.,.35,0.]:
		entry.set_open(v,true)
		expect(screen_pos.is_equal_approx(screen.global_position),"terminal stays behind door")
		expect(absf(door.mesh.size.x-maxf(.003,w*(1.-v)))<.001,"pocket trim")
		expect(door.visible==(v<1.),"glass clear at full opening")
	expect(door.position.is_equal_approx(start),"doors fully close")
	if rendering:
		var cam:Camera3D=stage.cam
		var original=cam.position
		var shift=[]
		for z in [kitchen,lip,stool]:
			var point=Vector3(7.31,1.25,z)
			var x=cam.unproject_position(point).x
			cam.position=original+Vector3.RIGHT
			shift.append(snappedf(x-cam.unproject_position(point).x,.01))
			cam.position=original
		expect(shift[2]>shift[1]+2. and shift[1]>shift[0]+5.,"projected motion increases with proximity")
		print("  ",id," at ",root.get_visible_rect().size," camera +1 m; wall / counter / seat [px] ",shift," z=",[kitchen,lip,stool])

func pod(host)->void:
	var pod_door=host.entries.dream
	var closed=pod_door.cradle.position
	var h:float=pod_door.canopy_panel.mesh.size.y
	pod_door.set_open(.5,true)
	expect(absf(pod_door.canopy_panel.mesh.size.y-h*.5)<.001,"canopy trim")
	expect(pod_door.cradle.position.z<closed.z-.05 and pod_door.cradle.position.y==closed.y,"chair slides along rail")
	pod_door.set_open(1.,true)
	expect(not pod_door.canopy_panel.visible and pod_door.cradle.is_visible_in_tree(),"chair remains visible")
	pod_door.set_open(.0,true)
	expect(pod_door.cradle.position.is_equal_approx(closed),"pod restored")


func freeze_test()->void:
	var room=stage.decor.life.rooms[0]
	var t:float=room.time
	var mobile=room.motions[0][0] if not room.motions.is_empty() else null
	var p=mobile.global_transform if mobile else Transform3D.IDENTITY
	var old:Transform3D=stage.cam.global_transform
	g.change("pause")
	for j in 4:stage.tick(1./60.)
	expect(t==room.time and old==stage.cam.global_transform,"frozen room and camera")
	if mobile:expect(p==mobile.global_transform,"hanging fixture freezes")
	g.change("play")
	stage.decor.update(1./60.,stage.hero.position,stage.cam)
	expect(room.time>t,"ambient clock restarts")
	if mobile:expect(p!=mobile.global_transform,"hanging fixture restarts")

func walk_both_ways(id:String)->void:
	var width:float=stage.stage_width
	var safety=stage.hero.position
	# Simulate a continuous diagonal dash into the rear wall. Each change
	# goes through the real input mapping, gait, collision and camera code.
	for side in [1,-1]:
		var direction="night_right" if side==1 else "night_left"
		Input.action_press(direction)
		Input.action_press("night_up")
		Input.action_press("night_dash")
		var a=1.61 if side==1 else width-1.61
		var from:Vector2=stage.walk_limit(Vector2(a,.74))
		stage.hero.position=Vector3(from.x,0.,from.y)
		stage.speed=Vector2.ZERO
		stage.update_camera(.0,true)
		var worst:=0.
		var offset:=0.
		var clipped:=false
		var count=0
		for j in int(width*28):
			var before:Vector3=stage.hero.position
			stage.walk(1./60.)
			var p:Vector3=stage.hero.position
			var w:Vector2=stage.decor.life.walkable(Vector2(p.x,p.z))
			offset=maxf(offset,absf(w.y-p.z))
			worst=maxf(worst,before.distance_to(p))
			stage.update_camera(1./60.)
			if rendering:
				var projected:Vector2=stage.cam.unproject_position(p)
				if not root.get_visible_rect().has_point(projected):clipped=true
			count+=1
			if (p.x-a)*side>width-3.35:break
		for action in [direction,"night_up","night_dash"]:Input.action_release(action)
		farthest=maxf(farthest,worst)
		walks+=1
		expect(count<int(width*28),id+" lateral movement not blocked "+str(side))
		expect(worst<=stage.RUN/60.+.0001,id+" no step exceeds dash speed "+str(worst))
		expect(offset<.001,id+" no clipping through props")
		expect(not clipped,id+" camera keeps feet inside the frame")
	stage.hero.position=safety
	stage.speed=Vector2.ZERO
	stage.moving=false
	stage.update_camera(.0,true)

func views()->void:
	var pref=g.archive.prefs.motion
	var pos=stage.hero.position
	var cam=stage.cam
	for enabled in [false,true]:
		g.archive.prefs.motion=enabled
		stage.hero.position=Vector3(8.72,0.,1.53)
		stage.update_camera(.0,true)
		var near_pos:Vector3=cam.position
		stage.hero.position.z=4.4
		stage.update_camera(.0,true)
		var far_pos:Vector3=cam.position
		expect((far_pos.z-near_pos.z>.49) if enabled else is_equal_approx(far_pos.z,near_pos.z),"follow setting")
		for j in 30:stage.update_camera(1./60.)
		expect(cam.position.is_equal_approx(far_pos),"no camera drift at rest")
	g.archive.prefs.motion=pref
	stage.hero.position=pos

func start()->void:
	change_scene_to_file("res://afterrain/episode.tscn")
	await scene_changed
	g=current_scene
	stage=g.city
	g.skip_save=true
	g.archive.latest={}
	g.begin_night()
	g.advance(true)
	g.set_process(false)
	g.set_physics_process(false)
	g.archive.prefs.motion=true
	expect(g.testing,"isolated progress")
	for id in GROUPS:
		enter(id)
		assemble(id)
		freeze_test()
		if id=="street":views()
		if not stage.track:walk_both_ways(id)
		await process_frame
	expect(walks==16,"eight exploration locations in both directions")
	print("INTERIOR ",("PASS" if errors==0 else "FAILED")," | ",checks," checks, ",errors," errors, ",groups," groups across ",GROUPS.size()," locations, ",walks," sweeps, max travel per frame %.4f m"%farthest)
	if errors:quit(1)
	else:g.close_game()
