extends SceneTree
# Diagnostic scene fixture. Each route uses the same entry and destination
# geometry, motion clock, sound events and saved landing as a normal crossing.
const Passage=preload("res://afterrain/core/crossing.gd")
const Landing={
	"home/street":[2.72,2.70,""],"street/home":[15.37,2.70,""],
	"office/street":[17.43,2.70,""],"street/office":[2.46,2.70,""],
	"laundry/street":[39.42,2.72,""],"street/laundry":[2.65,2.48,""],
	"platform/street":[45.02,2.70,""],"street/platform":[2.83,2.72,""],
	"platform/market":[2.90,3.3,"ambush"],"market/shaft":[2.72,3.3,"swarm"],
	"platform/shaft":[31.82,3.30,""],"shaft/platform":[22.61,2.41,""],
	"shaft/core":[5.28,3.30,"mantis"],"core/return":[17.34,2.70,""]
}
var g
var path: String
var options:PackedStringArray
var checks:=0
var errors:=0
var picture_no:=0
var screenshots:=false
func _initialize()->void:
	options=OS.get_cmdline_user_args()
	if not options.has("--last-call-test") or not OS.is_debug_build():
		quit(2)
		return
	call_deferred("start")
func expect(ok:bool,label:String)->void:
	checks+=1
	if not ok:
		push_error("FAILED "+label)
		errors+=1
func image_at(label:String)->void:
	if not screenshots:return
	picture_no+=1
	RenderingServer.force_draw(false)
	root.get_texture().get_image().save_png(path+"/%02d_%s.png"%[picture_no,label])
func start()->void:
	if options.has("--qa"):
		path=options[options.find("--qa")+1]
		screenshots=DisplayServer.get_name()!="headless"
	change_scene_to_file("res://afterrain/episode.tscn")
	await scene_changed
	g=current_scene
	g.skip_save=true
	g.archive.latest={}
	g.begin_night()
	g.advance(true)
	g.archive.prefs.tips=false
	g.get_node("Overlay/Interface").hide()
	g.audio.inspect_audio=true
	var n=0
	for route in Landing:
		n+=1
		if options.has("--only") and not options[options.find("--only")+1].split(",").has(str(n)):continue
		var a=route.split("/")[0]
		var b=route.split("/")[1]
		var socket=Passage.ROUTES[route][0]
		var d=Landing[route]
		g.v.flags={"kit":true,"line":true,"call":true,"brief":true}
		if a=="core":g.v.flags.merge({"mantis":true,"wake":true,"chip":true})
		if a=="shaft" or n==11:g.v.flags.merge({"warden":true,"swarm":true,"mimic":true})
		g.change("play")
		g.v.room=a
		g.v.fight=""
		var at=g.District.spot(a,socket)
		var lane=3.30 if a in ["shaft","market"] else 2.49
		g.v.pos=Vector2(clampf(at[1],1.97,g.District.PLACES[a][2]-1.97),lane)
		g.city.load_room(g)
		for j in 12:await process_frame
		g.audio.sounded.clear()
		var tag=route.replace("/","_")
		g.travel(b,d[0],d[1],d[2])
		var c=g.crossing
		var phase=0
		var passed=[false,false]
		var open_max=[.0,.0]
		var open_frames=[0,0]
		var last:Vector3=g.city.hero.position
		var worst=.0
		var previous_side=0
		var passenger_seen=[false,false]
		var i=0
		for frame in 425:
			await process_frame
			i=frame+1
			if g.mode!="transit":break
			var side=1 if g.arrived else 0
			var gate=c.door
			var p:Vector3=g.city.hero.position
			var throat:Vector3=p-gate.mouth
			var q:float=gate.phase
			open_max[side]=maxf(open_max[side],q)
			if q>.70:open_frames[side]+=1
			if side==previous_side:worst=maxf(worst,last.distance_to(p))
			var moving_back=side==0
			if (last.z-gate.mouth.z)*throat.z<=.0 and previous_side==side and absf(last.z-p.z)>.0001:
				passed[side]=true
				expect(q>.84,route+" leaves opened before crossing")
				expect(absf(throat.x)<.22,route+" within jambs")
				expect(g.city.hero.alpha_value>.77,route+" visible crossing")
			if c.passenger and c.passenger.actor.alpha_value>.65 and absf(throat.z)<.41:passenger_seen[side]=true
			var u:float=1.-(c.approach-c.clock)/maxf(.001,c.approach) if moving_back else c.clock/c.arrival_length
			if (phase==0 and q>.05) or (phase==1 and q>.53) or (phase==2 and q>.99) or (phase==3 and throat.z<-.06) or (phase==4 and q<.59) or (phase==5 and side==1 and q>.36) or (phase==6 and side==1 and q>.89) or (phase==7 and side==1 and throat.z>.15) or (phase==8 and side==1 and q<.66 and passed[1]) or (phase==9 and side==1 and u>.94):
				image_at(tag+"_"+str(phase))
				phase+=1
			previous_side=side
			last=p
		expect(g.v.room==b and g.mode=="play",route+" arrives")
		expect(c.locked and c.door.did_close,route+" relocks at both ends")
		expect(passed[0] and passed[1],route+" crosses both planes")
		expect(open_max[0]>.98 and open_max[1]>.98,route+" full travel")
		expect(open_frames[0]>5 and open_frames[1]>5,route+" dwell time")
		expect(g.v.pos.distance_to(Vector2(d[0],d[1]))<.025,route+" ends at gameplay position")
		expect(worst<.245,route+" no within-scene teleport")
		if a=="core":
			expect(passenger_seen[0] and passenger_seen[1],route+" passenger")
			for j in 6:
				for k in 19:await process_frame
				image_at(tag+"_return"+str(j))
		print("GATE ",n," ",route," frames ",i," max step %.3f"%worst," full open ",open_frames," cues ",g.audio.sounded.size()," images ",phase)
	if errors==0:print("PASS thresholds ",checks," checks")
	else:
		print("FAIL thresholds ",errors," / ",checks)
		quit(1)
		return
	g.close_game()