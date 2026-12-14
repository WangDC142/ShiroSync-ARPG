extends SceneTree
# The clock is real physics time. Only the initial room / inventory are staged.
var g
var path:=""
var opts:PackedStringArray
var serial:=0
var errors:=0
var checks:=0
func _initialize()->void:
	opts=OS.get_cmdline_user_args()
	if not opts.has("--last-call-test") or not OS.is_debug_build():
		quit(2)
		return
	if opts.has("--qa"):path=opts[opts.find("--qa")+1]
	call_deferred("start")
func expect(cond:bool,msg:String)->void:
	checks+=1
	if not cond:
		errors+=1
		push_error("FAILED "+msg)
func snap(id:String)->void:
	serial+=1
	if path.is_empty() or DisplayServer.get_name()=="headless":return
	RenderingServer.force_draw(false)
	root.get_texture().get_image().save_png(path+"/%02d_%s.png"%[serial,id])
func frames(k:int)->void:
	for i in k:await process_frame
func start()->void:
	change_scene_to_file("res://afterrain/episode.tscn")
	await scene_changed
	g=current_scene
	g.skip_save=true
	g.archive.latest={}
	g.begin_night()
	g.advance(true)
	g.get_node("Overlay/Interface").hide()
	for flag in ["notice","call","ambush","mantis","wake","line"]:g.mark(flag)
	var scenes=[
		["street","archive",12.22,1.35],["platform","phone",9.98,1.58],
		["platform","ticket",5.29,1.74],["core","trace",9.74,1.82],
		["shaft","fuse",14.29,3.3],["market","relay",20.62,3.3],
		["home","cat",2.91,1.36],["home","pc",10.94,1.62],
		["laundry","washer",5.93,1.7],["street","soda",30.88,1.54]]
	for i in scenes.size():
		var slot=scenes[i]
		var id:String=slot[1]
		if i==1:g.mark("kit")
		if opts.has("--only") and not opts[opts.find("--only")+1].split(",").has(id):
			serial+=6
			continue
		g.v.room=slot[0]
		g.v.pos=Vector2(slot[2],slot[3])
		g.v.fight=""
		g.change("play")
		g.city.load_room(g)
		g.city.update_camera(.0,true)
		await frames(6)
		var rig=g.city.decor.life.handles
		var setpiece=g.city.decor.life.stuff
		var before=g.v.credits
		print("TEST ",id," target ",g.city.highlighted)
		expect(g.city.highlighted==id,id+" focus")
		snap(id+"_before")
		g.interact()
		await frames(11)
		snap(id+"_reach")
		if id!="soda":expect(rig.was_touching,id+" visible reach")
		if id=="archive":expect(absf(rig.catches[0].rotation.x)>1.0,"unlock")
		await frames(12)
		snap(id+"_contact")
		if id=="archive":expect(rig.raised>.07 and rig.raised<.96,"hinge moves")
		if id=="phone":expect(rig.ring>.61 and rig.handset.position.distance_to(g.city.hero.position+Vector3.UP*1.56)<.32,"receiver at ear")
		if id in ["ticket","trace","fuse"]:expect(rig.token.position.distance_to(rig.original)>.14,"item lifted "+id)
		if id=="soda":expect(setpiece.kiosk.visible,"battery ejected")
		await frames(18)
		snap(id+"_take")
		if id=="relay":expect(rig.dial.rotation.z>1.45,"switch travel")
		if id=="archive":
			expect(rig.reward.visible and rig.raised>.99,"loot clear")
			expect(g.v.credits==before+12,"credited once")
		await frames(19)
		snap(id+"_late")
		if g.mode=="dialogue" and id!="relay":g.advance(true)
		await frames(36)
		if id=="phone":expect(rig.ring<.001 and rig.handset.position.distance_to(rig.PHONE)<.085,"phone back")
		if id=="archive":expect(not rig.reward.visible and rig.raised>.99 and g.city.highlighted!="archive","persistent empty case")
		if id in ["ticket","trace","fuse"]:expect(not rig.token.visible,"no duplicate "+id)
		snap(id+"_rest")
	print("PROPS ","PASS" if not errors else "FAIL"," | ",checks," assertions · ",errors," errors")
	if errors>0:quit(1)
	else:g.close_game()