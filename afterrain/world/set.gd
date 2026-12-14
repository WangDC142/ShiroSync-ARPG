extends Node3D

const LightField=preload("res://afterrain/world/lightfield.gd")
var illumination=LightField.new()
const Life=preload("res://afterrain/world/citylife.gd")
const Surface=preload("res://afterrain/world/surface.gdshader")
const Figure=preload("res://afterrain/world/figure.gd")
const FONT=preload("res://afterrain/font/NotoSansSC-900.ttf")
const TECH=preload("res://prologue/type/Rajdhani-SemiBold.ttf")
const LEDGES=[
	# left, right, deck height
	[-1.0,6.35,0.0],[5.30,10.10,1.46],[12.05,17.30,1.46],
	[19.35,24.55,.68],[24.5,37.0,0.0]
]
const RAIL_X=5.76
const Porter=preload("res://afterrain/world/porter.gd")
const Resident=preload("res://afterrain/world/resident.gd")
const Watch=preload("res://afterrain/world/watch.gd")
var locals:Dictionary={}
var passenger
var stage
var art
var materials: Dictionary={}
var fronts: Dictionary={}
var life
var skin: Array=[]
var actors: Dictionary={}
var pedestrians: Array=[]
var dimmable: Array=[]
var taxis: Array=[]
var steam: Array[Vector3]=[]
var clock := 0.0
var scene := ""
var is_wet := false
var cycle := -1

func surface(id: String, at: Vector3, sz: Vector2, region: Vector2, kind: int, image_type: int, color: Color=Color.WHITE) -> MeshInstance3D:
	var obj=MeshInstance3D.new()
	obj.name=id.capitalize()+("Deck" if kind==1 else "Elevation")
	obj.mesh=QuadMesh.new()
	obj.mesh.size=sz
	obj.position=at
	if kind==1: obj.rotation.x=-PI*.5
	var m=ShaderMaterial.new()
	m.shader=Surface
	m.set_shader_parameter("panorama",art.tex(id))
	m.set_shader_parameter("portion",region)
	m.set_shader_parameter("surface_kind",kind)
	m.set_shader_parameter("scene",image_type)
	m.set_shader_parameter("wet",is_wet)
	m.set_shader_parameter("tint",color)
	var pixels: Vector2=art.tex(id).get_size()
	m.set_shader_parameter("grid",pixels*(.76 if pixels.x>1200. else 1.))
	obj.material_override=m
	obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(obj)
	skin.append(m)
	return obj

func cyclorama(id: String, left: float, width: float, y_uv: float, wall_height: float, art_id: int, tone: Color=Color.WHITE) -> void:
	var wall=surface(id,Vector3(left+width*.5,wall_height*.5,0),Vector2(width+.014,wall_height+.009),Vector2(0,y_uv),0,art_id,tone)
	fronts[id]=[wall,left,width,wall_height,y_uv]
	surface(id,Vector3(left+width*.5,0,5.5),Vector2(width+.02,11.01),Vector2(y_uv,1.),1,art_id,tone)

func paint(c: String) -> StandardMaterial3D:
	if materials.has(c): return materials[c]
	var m=StandardMaterial3D.new()
	m.albedo_color=Color(c)
	m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	if c.length()==9:
		m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		m.render_priority=1
	materials[c]=m
	return m

func beam(label: String, center: Vector3, size: Vector3, c: String, holder: Node3D=null) -> MeshInstance3D:
	var obj=MeshInstance3D.new()
	obj.name=label
	obj.mesh=BoxMesh.new()
	obj.mesh.size=size
	obj.material_override=paint(c)
	obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	obj.position=center
	if holder!=null: holder.add_child(obj)
	else: add_child(obj)
	return obj

func signboard(caption: String, p: Vector3, px: float, ink: String, use_cn:=false, parent: Node3D=null) -> Label3D:
	var l=Label3D.new()
	l.text=caption
	l.font=FONT if use_cn else TECH
	l.font_size=64
	l.outline_size=2
	l.pixel_size=px/64.0
	l.modulate=Color(ink)
	l.position=p
	l.double_sided=false
	l.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR
	if parent: parent.add_child(l)
	else: add_child(l)
	return l

func fig(id: String, pic: String, x: float, z: float, h: float, flip:=false, radius:=.64, y:=0.0):
	var f=Figure.new(art,is_wet and radius>.1,radius)
	f.name=id
	add_child(f)
	f.position=Vector3(x,y,z)
	f.show_frame(pic,h,flip)
	f.update_ground(0.,y)
	actors[id]=f
	return f

func prop(id: String, pic: String,x: float,z: float,h: float,mirror:=false,y:=0.0):
	return fig(id,pic,x,z,h,mirror,0.0,y)

func assemble(owner_stage,room: String,flags: Dictionary) -> void:
	stage=owner_stage
	art=stage.art
	scene=room
	is_wet=room in ["street","return","platform","market","core","roof"]
	match room:
		"home": apartment()
		"street","return": avenue(flags)
		"office": dispatch()
		"laundry": sunset()
		"roof": cyclorama("rooftop",0,22,.682,5.96,8,Color(.86,.89,.95))
		"platform": skyway(flags)
		"market": undercity()
		"shaft": gallery(flags)
		"core": lab(flags)
	life=Life.new()
	life.name="CityLife"
	add_child(life)
	life.build(self)
	illumination.prepare(scene)
	apply_state(flags)
	for id in actors:
		var figure=actors[id]
		if figure is Figure and (Resident.CAST.has(figure.picture) or Watch.CAST.has(figure.picture)):
			var entry=art.cut(figure.picture)
			var resident=Watch.new() if Watch.CAST.has(figure.picture) else Resident.new()
			resident.fit(figure,entry.source,entry.atlas.region)
			locals[id]=resident
	if actors.has("man"):
		passenger=Porter.new()
		passenger.mount(self)

func apartment() -> void:
	cyclorama("apartment",0,18,.744,5.53,1)
	steam.append(Vector3(8.15,1.727,.354))
	# Physical door jambs and a low rail on the near side frame the playable strip.
	for x in [.16,17.84]:
		beam("Jamb",Vector3(x,2.8,.14),Vector3(.24,5.60,.35),"#131e2a")
		beam("Copper",Vector3(x,2.52,.33),Vector3(.05,5,.045),"#623a39")
		beam("FloorLamp",Vector3(x,.45,.35),Vector3(.074,.26,.06),"#f5a970")
	near_rail(-.8,3.25,7.74,.51,false)
	near_rail(14.7,19,7.74,.51,false)
	beam("Threshold",Vector3(16.43,.017,.21),Vector3(1.61,.02,.27),"#9a5d50")
	beam("SafeEdge",Vector3(16.43,.03,.31),Vector3(1.57,.012,.06),"#f1ae6a")

func sunset() -> void:
	cyclorama("laundry",0,19.5,.734,5.79,7)
	for at in [.22,19.28]:
		beam("Doorframe",Vector3(at,2.83,.08),Vector3(.14,5.7,.19),"#232633")
	near_rail(-.4,2.2,7.9,.37,false)
	near_rail(16.6,20.,8.1,.51,false)
	steam.append(Vector3(5.34,1.31,.28))

func dispatch() -> void:
	cyclorama("dispatch",0,21,.699,5.98,2)
	fig("leo","leo",10.98,1.13,1.96,true)
	fig("officer","officer",17.32,.95,1.74,true)
	fig("ema","ema",7.34,1.13,1.82)
	fig("luna","luna",14.09,.95,1.79,true)
	fig("haruka","haruka",19.36,2.2,1.80,true)
	near_rail(4,6.65,7.84,.43,false)
	near_rail(17.4,19.82,7.7,.48,false)
	steam.append(Vector3(3.019,1.585,.632))
	for j in 4:
		beam("Guide",Vector3(1.05+j*.34,.014,.42),Vector3(.17,.024,.085),"#6cd8c1")

func avenue(flags: Dictionary) -> void:
	var early=scene=="return"
	var tone=Color.WHITE
	cyclorama("daybreak" if early else "avenue",0,24,.757,6.64,3,tone)
	if not early: cyclorama("arcade",24,24,.774,6.65,4,tone)
	fig("yu","yu",7.55,1.08,1.74)
	if early:
		fig("man","man",8.94,1.31,1.85)
		if flags.has("delivery"): fig("zhou","zhou",10.76,1.22,1.74,true)
		fig("team","ema",12.84,1.71,1.78,true)
		fig("luna","luna",14.29,1.03,1.72,true)
		fig("haruka","haruka",15.92,1.21,1.79,true)
		for x in [.62,22.85]:
			var maple=prop("Dawn"+str(x),"street_tree",x,5.84,4.38,x>20.)
			maple.set_tint(Color(1.,.76,.71))
			dimmable.append([maple,1.51])
		for x in [4.26,12.6,19.02]: near_rail(x,x+2.53,7.74,.54,false)
		return
	else:
		fig("zhou","zhou",26.73,1.28,1.75)
		fig("citizen","street_pedestrian2",38.06,1.36,1.75,true)
	# Pier at the join and two deep foreground trees form a moving frame.
	beam("TransferPier",Vector3(24,3.34,.37),Vector3(.59,6.68,.77),"#132033")
	beam("PierRim",Vector3(23.78,3.34,.78),Vector3(.062,6.67,.061),"#486071")
	for j in 7:
		var strut=beam("Strut",Vector3(24,.51+j*.98,.8),Vector3(.082,1.03,.05),"#354052")
		strut.rotation.z=.45 if j%2==0 else -.45
	beam("TransitPanel",Vector3(24,2.31,.89),Vector3(1.52,.62,.13),"#112333")
	beam("Backlight",Vector3(24,2.61,.97),Vector3(1.46,.03,.033),"#ff7248")
	signboard("07   /   METRO   >",Vector3(24,2.31,.974),.205,"#ffddac")
	for x in [.3,22.11,35.73,47.81]:
		var tree=prop("Maple"+str(x),"street_tree",x,5.94,4.42,x>25)
		tree.set_tint(Color(.53,.52,.65))
		dimmable.append([tree,1.48])
	for x in [4.26,12.6,19.02,28.5,41.93]:
		near_rail(x,x+2.53,7.74,.54,true)
	for i in 5:
		var x:float=[3.6,11.5,21.3,31.42,41.03][i]
		var model: String="raincoat0" if i%2==0 else "rider0"
		var z=5.51 if i%2==0 else (1.84 if i==1 else 1.57)
		var ped=fig("Passer"+str(i),model,x,z,2.04 if i%2==0 else 1.86)
		ped.set_tint(Color(.54,.63,.77))
		pedestrians.append([ped,x,2.5+i*.29,.47+.044*i,model.left(-1)])
		dimmable.append([ped,.9])
	for i in 2:
		var car=prop("Cab"+str(i),"street_taxi",0,8.29+i*.85,1.13,i==1,-.36)
		car.set_tint(Color(.41,.49,.65))
		taxis.append(car)
		dimmable.append([car,2.4])

func skyway(flags: Dictionary) -> void:
	cyclorama("concourse",0,25,.761,6.38,0)
	fig("phone","phone",10.9,.85,2.29,false,.43)
	fig("machine","vendor_closed",16.35,1.48,1.994,false,.89)
	fig("pass","item_intel",4.55,1.52,.38,false,.18,.03)
	near_rail(.1,3.6,7.9,.55,true)
	near_rail(19.51,25.1,7.9,.55,true)
	for x in [6.6,20.9]:
		beam("PlatformStrip",Vector3(x,.014,.48),Vector3(2.12,.02,.091),"#e48a42")

func undercity() -> void:
	cyclorama("market",0,24,.911,8.52,0,Color(.74,.76,.85))
	for x in [1.33,8.36,16.8,23.3]:
		near_rail(x-1.,x+.9,8.45,.56,true)
		for j in 3:
			var y=.14+j*.07
			beam("Pipe",Vector3(x,y,.36),Vector3(1.76,.06,.072),"#232738")
	steam.append(Vector3(4.18,.05,.74))
	steam.append(Vector3(17.61,.15,.74))
	cabinet("relay",20.06,1.07,0.)

func near_rail(a: float,b: float,z: float,h: float,lit: bool) -> void:
	var width=b-a
	for k in [a,(a+b)*.5,b]:
		beam("Picket",Vector3(k,h*.5,z),Vector3(.08,h,.12),"#0a1524")
		beam("Shoe",Vector3(k,.09,z),Vector3(.186,.18,.152),"#142132")
		if lit: beam("Lamp",Vector3(k,h+.019,z),Vector3(.092,.042,.09),"#ff8b53")
	for k in [h*.36,h]:
		beam("Rail",Vector3(a+.5*width,k,z),Vector3(width+.12,.07,.14),"#091523")
		beam("RailGlint",Vector3(a+.5*width,k+.035,z+.05),Vector3(width+.1,.013,.04),"#32465b")

func cabinet(id: String,x: float,z: float,y: float) -> void:
	var model:String={"relay":"terminal","recorder":"stereo","gate":"lock"}[id]
	var h:float={"relay":1.65,"recorder":1.13,"gate":2.94}[id]
	fig(id,model,x,z,h,false,.83,y)

func gallery(flags: Dictionary) -> void:
	var rear=surface("spillway",Vector3(18,1.86,-4),Vector2(43.0,14.65),Vector2(0,1),0,5,Color(.68,.73,.81))
	# Its source is a wall from ceiling to pit. Expose its baseline for
	# the same mask operations as street-level architecture.
	fronts["spillway"]=[rear,-3.5,43.,14.65,1.,-5.465]
	for edge in LEDGES:
		var x1:float=edge[0]
		var x2:float=edge[1]
		var y:float=edge[2]
		var w=x2-x1
		var mid=(x1+x2)*.5
		var walk=Node3D.new()
		walk.position=Vector3(mid,y,3.27)
		walk.name="MaintenanceSpan"+str(LEDGES.find(edge))
		add_child(walk)
		beam("Deck",Vector3(0,-.19,0),Vector3(w,.38,2.04),"#222e3d",walk)
		beam("Skirt",Vector3(0,-.31,0),Vector3(w-.09,.21,2.125),"#0a1524",walk)
		beam("Rim",Vector3(0,-.015,1.04),Vector3(w,.083,.13),"#7695a0",walk)
		beam("Lip",Vector3(0,-.064,1.09),Vector3(w,.034,.047),"#1a4050",walk)
		var segments=ceili(w/2.56)
		for idx in segments:
			var part_w=w/segments
			surface("deck",Vector3(x1+(idx+.5)*part_w,y-.289,4.403),Vector2(part_w+.003,.64),Vector2(0.,.96),0,0,Color(.83,.89,1.))
		var count=ceili(w/.76)
		for j in count:
			var dx=-w*.5+(j+.5)*w/count
			beam("Grip",Vector3(dx,.004,0),Vector3(w/count-.022,.012,1.91),"#46576a" if j%2==0 else "#3d5062",walk)
			for k in 3:
				beam("Tread",Vector3(dx,.011,-.71+.31*k),Vector3(w/count*.64,.01,.044),"#222e37",walk)
			beam("Repeater",Vector3(dx,-.22,1.09),Vector3(.055,.05,.034),"#71828a",walk)
			if j%3==0: beam("Window",Vector3(dx,-.12,1.10),Vector3(.36,.056,.056),"#8cfdec",walk)
		for s in [-1.,1.]:
			beam("Paint",Vector3((w*.5-.31)*s,.024,0),Vector3(.57,.032,1.96),"#dda049",walk)
			for k in 4:
				beam("Chevron",Vector3((w*.5-.32)*s,.045,-.7+k*.45),Vector3(.50,.016,.21),"#222a34",walk).rotation.y=.28
			beam("Bracing",Vector3((w*.5-.6)*s,-1.10,.47),Vector3(.152,1.98,.23),"#142235",walk).rotation.z=-s*.59
			beam("Plinth",Vector3((w*.5-1.22)*s,-2.66,.48),Vector3(.36,4.8,.36),"#0c1726",walk)
		# Break the fencing at both elevator landings.
		var runs=[[x1+.09,x2-.09]]
		if x1<.0:runs=[[x1+.09,1.92],[4.,x2-.09]]
		if x1>24.:runs=[[x1+.09,32.62],[35.11,x2-.09]]
		for run in runs:
			var len_x:float=run[1]-run[0]
			var centre:float=(run[0]+run[1])*.5-mid
			var divisions=ceili(len_x/1.93)
			for j in divisions+1:
				var dx=run[0]-mid+len_x*j/divisions
				beam("FencePost",Vector3(dx,.4,-.91),Vector3(.058,.84,.073),"#264354",walk)
			beam("Rail",Vector3(centre,.75,-.91),Vector3(len_x,.067,.07),"#b47a42",walk)
			beam("LowerRail",Vector3(centre,.31,-.91),Vector3(len_x,.038,.055),"#1d3747",walk)
	# Project the lowest tread beyond the overhead deck so the whole ladder
	# is reachable without passing through the upper platform.
	beam("Footing",Vector3(5.36,-.124,4.49),Vector3(1.99,.236,.82),"#32465a")
	beam("FootingLip",Vector3(5.36,-.074,4.92),Vector3(2.,.076,.081),"#182a37")
	for j in 14:
		beam("Serration",Vector3(4.43+j*.144,.003,4.622),Vector3(.031,.013,.52),"#738290" if j<10 else "#eda54b")
	for side in [-1,1]:
		var sx=RAIL_X+.32*side
		beam("Ladder",Vector3(sx,1.14,4.415),Vector3(.063,2.3,.075),"#c57834")
		beam("Bevel",Vector3(sx-.022,1.14,4.46),Vector3(.017,2.3,.018),"#ffd477")
		beam("Handle",Vector3(sx,2.29,4.25),Vector3(.065,.071,.39),"#f5ad52")
		beam("Flange",Vector3(sx,1.443,4.378),Vector3(.107,.137,.13),"#9a5426")
		for h in [.18,.67,1.15,1.47,1.94]:
			beam("Collar",Vector3(sx,h,4.435),Vector3(.087,.063,.09),"#825439")
			beam("Rivet",Vector3(sx,h,4.487),Vector3(.024,.024,.02),"#ffdb89")
	for r in 8:
		var y=.13+r*.233
		beam("Rung",Vector3(RAIL_X,y,4.409),Vector3(.61,.038,.083),"#bc803b")
		beam("Tread",Vector3(RAIL_X,y+.018,4.42),Vector3(.61,.019,.083),"#ffe4a0")
	cabinet("recorder",15.03,2.72,1.46)
	cabinet("gate",31.97,2.23,0.)
	actors.gate.show_frame("lock",1.46,true)
	for j in [8.7,16.42,21.98,29.92]:
		signboard(">>",Vector3(j,(2.03 if j<19 else 1.24 if j<24 else .63),2.64),.32,"#ffd697")

func lab(flags: Dictionary) -> void:
	cyclorama("reservoir",0,21,.72,6.53,6)
	fig("man","man",7.44,1.85,1.86)
	fig("chip","item_chip",10.62,1.55,.56,false,.43,.29)
	fig("leo","leo",16.1,1.57,1.97,true)
	for x in [2.85,17.41]:
		near_rail(x-2.,x+1.81,8.26,.47,true)

func apply_state(f: Dictionary) -> void:
	if actors.has("pass"): actors.pass.visible=not f.has("name")
	if actors.has("machine"): actors.machine.visible=not f.has("mimic") and stage.data.fight!="mimic"
	if scene=="core":
		for k in ["man","leo","chip"]: actors[k].visible=f.has("mantis")
		actors.chip.visible=f.has("mantis") and not f.has("chip")
	if scene=="street":
		if f.has("voice"): actors.yu.set_tint(Color(1.04,.96,.91))
	if scene=="office" and f.has("brief"):
		actors.leo.show_frame("leo",1.96,false)

func update(dt: float, pos: Vector3, cam: Camera3D) -> void:
	clock+=dt
	life.advance(dt)
	if passenger:passenger.update(dt,pos)
	for m in skin: m.set_shader_parameter("age",clock)
	var game=stage.g
	var speaker:String=game.story[game.line][0] if game.mode=="dialogue" and game.line<game.story.size() else ""
	for id in actors:
		var f=actors[id]
		if not f.visible or not f is Figure: continue
		if locals.has(id):locals[id].perform(self,dt,speaker)
		elif id in ["man","citizen"]: f.breathe(clock)
		if id in ["chip","pass"] and life.handles.token!=f: f.position.y=.24+sin(clock*2.9)*.066
		if f.wet: f.update_ground(clock)
	for unit in pedestrians:
		var f=unit[0]
		var t:float=clock*unit[3]+unit[1]
		var forward=cos(t)>0
		f.position.x=unit[1]+sin(t)*unit[2]
		f.show_frame(unit[4]+str(floori(absf(f.position.x-unit[1]+unit[2])*2.55)%4),f.height,not forward)
		f.body.position.y+=.016*sin(clock*8.+unit[1])-(f.body.position.y-(f.feet-.5)*f.height)
	for j in taxis.size():
		var u=fposmod(clock*.078+j*.51,1.)
		taxis[j].position.x=lerpf(-6,54,u) if j==0 else lerpf(54,-6,u)
	for d in dimmable:
		var f=d[0]
		var factor_z:float=(f.position.z-pos.z)/(cam.position.z-pos.z)
		var cross_x=lerpf(pos.x,cam.position.x,factor_z)
		var cover:bool=factor_z>0 and absf(cross_x-f.position.x)<d[1]
		f.factor=move_toward(f.factor,.19 if cover else .94,dt*4)
		f.fade(f.factor)
	illumination.advance(self)
