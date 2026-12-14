extends "res://afterrain/world/workshop.gd"

# An elevation is only the skin of a building. Remove it at the opening,
# finish the jambs and put the back wall, work surface and loose objects at
# independent world coordinates. No camera offset or time-driven parallax.
const FACTORY={
	"Pump":Rect2(43,6,338,389),"HandWheel":Rect2(451,43,345,345),
	"Bulkhead":Rect2(931,9,220,382),"GlassTube":Rect2(126,414,175,411),
	"Rack":Rect2(508,423,229,405),"Cutoff":Rect2(897,419,291,398),
	"Horn":Rect2(17,887,388,308),"Spool":Rect2(437,862,383,383),
	"Luggage":Rect2(851,886,382,324)
}
const ARCADE={
	"Simulator":Rect2(100,47,358,447),"Vendor":Rect2(633,45,273,448),
	"Capsule":Rect2(1150,66,209,428),"Tube":Rect2(89,572,395,398),
	"Reader":Rect2(681,544,170,425),"Planter":Rect2(993,548,487,424)
}
const ROOM={
	"Claret":Rect2(73,38,236,308),"Chair":Rect2(420,33,249,313),
	"Shoes":Rect2(745,119,304,189),"Coat":Rect2(1133,11,253,341),
	"Ivy":Rect2(53,371,292,373),"Lamp":Rect2(444,398,207,289),
	"Cans":Rect2(781,383,243,311),"Books":Rect2(1106,431,313,225),
	"Coffee":Rect2(87,802,241,211),"Pens":Rect2(426,755,226,295),
	"Scarf":Rect2(751,752,287,308),"Fan":Rect2(1134,731,247,328)
}
const PLASTER=Rect2(5,6,613,615)
const SAGE=Rect2(635,8,610,610)
const RIBBED=Rect2(7,635,611,607)
const DRAWERS=Rect2(635,635,612,611)
const TILE=Rect2(3,3,1248,309)
const TIMBER=Rect2(3,315,1248,309)
const STEEL=Rect2(3,629,1248,309)
const SHUTTER=Rect2(3,946,1248,297)
const OAK=Rect2(381,342,103,251)
const FIXTURES={
	"Stool":Rect2(69,26,232,327),"Can":Rect2(408,23,273,331),
	"China":Rect2(778,32,252,321),"Chopsticks":Rect2(1140,20,249,333),
	"Soup":Rect2(22,402,326,280),"Brass":Rect2(408,399,275,282),
	"Caddy":Rect2(731,426,341,249),"Noodles":Rect2(1114,423,314,235),
	"Ladles":Rect2(36,722,294,348),"Wireless":Rect2(377,804,326,258),
	"Linen":Rect2(746,734,323,333),"Teapot":Rect2(1101,756,302,310)
}
const IRON=Color("172331")
const EDGE=Color("516471")
const BLACK=Color("0d1420")
const BRASS=Color("a96538")
const WOOD=Color("492833")
const MAPS=preload("res://afterrain/world/veneers.gdshader")
var life
var setpiece
var part:Node3D
var levels:Dictionary={}
var bounds:Array=[]
var active_faces:Dictionary={}
var materials:Dictionary={}
var motions:Array=[]
var keys:Dictionary={}
var outer:=[]
var rotation_nodes:Array=[]
var level:=0
var cloths:=[]
var deferred:=[]
var width_scale:=1.

func install(host)->void:
	start(host.d)
	life=host
	setpiece=host.stuff
	construct()
	flush()

func construct()->void:
	pass

func section(label:String,layer:int)->void:
	flush()
	level=layer
	if not levels.has(layer):levels[layer]=group("Plane%d"%layer,Vector3.ZERO)
	part=group(label,Vector3.ZERO,levels[layer])
	keys[label]=part

func inspect_depth(limit:int)->void:
	for k in levels:levels[k].visible=k<=limit
	for item in outer:item[0].visible=item[1]<=limit

func restrict(x:float,half:float,front:float,corner:=.18)->void:
	# A continuous rounded edge lets players slide past a counter even when
	# holding a diagonal direction. No navigation changes in combat arenas.
	bounds.append(Vector4(x-half,x+half,front,corner))

# Round corners meet a tangent instead of dropping vertically to the rear
# aisle. A diagonal run can slide along a chair without a one-frame jump.
static func rounded_front(offset:float,front:float,radius:float)->float:
	if offset<=.0:return front
	if offset<radius*.70710678:
		return front-radius+sqrt(maxf(.0,radius*radius-offset*offset))
	return front+radius*.41421356-offset

func collides(p:Vector2)->Vector2:
	for edge in bounds:
		if p.y>=edge.z:continue
		var dx=maxf(edge.x-p.x,p.x-edge.y)
		p.y=maxf(p.y,rounded_front(dx,edge.z,edge.w))
	return p

func advance(dt:float)->void:
	super.advance(dt)
	for unit in rotation_nodes:
		unit[0].rotation.z=fposmod(unit[0].rotation.z+dt*unit[1],TAU)
	for a in motions:
		a[0].rotation.z=a[1]+a[2]*(sin(time*a[3]+a[4])+.24*sin(time*(a[3]+.95)+.5*a[4]))

func flush()->void:
	if not part:return
	bake(part)
	for pic in active_faces:
		var geom=active_faces[pic]
		var data=[]
		data.resize(Mesh.ARRAY_MAX)
		data[Mesh.ARRAY_VERTEX]=geom[0]
		data[Mesh.ARRAY_TEX_UV]=geom[1]
		data[Mesh.ARRAY_COLOR]=geom[2]
		data[Mesh.ARRAY_INDEX]=geom[3]
		var f=MeshInstance3D.new()
		f.name=pic.capitalize().replace(" ","")+"Faces"
		f.mesh=ArrayMesh.new()
		f.mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
		if not materials.has(pic):
			var mat=ShaderMaterial.new()
			mat.shader=MAPS
			mat.set_shader_parameter("surface_map",art.tex(pic))
			materials[pic]=mat
		f.material_override=materials[pic]
		f.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		part.add_child(f)
	active_faces.clear()

func rotary(label:String,pic:String,cell:Rect2,center:Vector3,diameter:float,rate:float,ink:=Color.WHITE)->MeshInstance3D:
	var dim:Vector2=art.tex(pic).get_size()
	var obj=plate(pic,center,Vector2.ONE*diameter,Rect2(cell.position/dim,cell.size/dim),24,ink,0,part)
	obj.name=label
	rotation_nodes.append([obj,rate])
	return obj

func surface_data(pic:String)->Array:
	if not active_faces.has(pic):
		active_faces[pic]=[PackedVector3Array(),PackedVector2Array(),PackedColorArray(),PackedInt32Array()]
	return active_faces[pic]

# Atlas coordinates here are native pixels. Geometry uses metric units.
# p0, p1, p2, p3 start at upper left and go clockwise as seen from outside.
func face(pic:String,cell:Rect2,p0:Vector3,p1:Vector3,p2:Vector3,p3:Vector3,c:=Color.WHITE)->void:
	var arr=surface_data(pic)
	var n:int=arr[0].size()
	var dim:Vector2=art.tex(pic).get_size()
	var a=(cell.position+Vector2(.52,.52))/dim
	var b=(cell.end-Vector2(.52,.52))/dim
	arr[0].append_array(PackedVector3Array([p0,p1,p2,p3]))
	arr[1].append_array(PackedVector2Array([a,Vector2(b.x,a.y),b,Vector2(a.x,b.y)]))
	for j in 4:arr[2].append(c)
	for j in [0,1,2,0,2,3]:arr[3].append(n+j)

func fascia(pic:String,cell:Rect2,x:float,y:float,w:float,h:float,z:float,c:=Color.WHITE)->void:
	var a=Vector3(x-w*.5,y+h,z)
	var b=Vector3(x+w*.5,y,z)
	face(pic,cell,a,Vector3(b.x,a.y,z),b,Vector3(a.x,b.y,z),c)

func solid(pic:String,cell:Rect2,x:float,y:float,w:float,h:float,back:float,front:float,c:=Color.WHITE,side:=STEEL,edge:=Color(.62,.62,.69))->void:
	# A fully textured front, top and two returns. The reverse closure is
	# optional: a one-sided wall behind furniture can never be seen from back.
	var l=x-w*.5
	var r=x+w*.5
	var t=y+h
	fascia(pic,cell,x,y,w,h,front,c)
	var left=Vector3(l,t,front)
	var right=Vector3(r,t,front)
	var far=Vector3(0.,0.,back-front)
	var bottom=Vector3.DOWN*h
	var ends=side
	ends.size.x=clampf(side.size.y*(front-back)/maxf(.04,h),4.,side.size.x)
	face("joinery",ends,left+far,left,left+bottom,left+far+bottom,edge)
	face("joinery",ends,right,right+far,right+far+bottom,right+bottom+far,edge*.84)
	var span=side
	span.size.y=clampf(span.size.x*(front-back)/w,4.,side.size.y)
	face("joinery",span,left+far,right+far,right,left,edge*1.43)
	face("joinery",span,left+bottom,right+bottom,right+bottom+far,left+bottom+far,edge*.47)

func trace(pic:String,cell:Rect2,z:float,c:=Color.WHITE,side:=STEEL,back:=-.02,edge:=Color(.64,.65,.74))->Vector3:
	var tl=coord(pic,cell.position.x,cell.position.y)
	var br=coord(pic,cell.end.x,cell.end.y)
	var w=br.x-tl.x
	var h=tl.y-br.y
	solid(pic,cell,(tl.x+br.x)*.5,br.y,w,h,back,z,c,side,edge)
	return Vector3((tl.x+br.x)*.5,(tl.y+br.y)*.5,z)

func coord(pic:String,x:float,y:float,z:=.0)->Vector3:
	var px:Vector2=art.tex(pic).get_size()
	return metric(pic,x*985./px.x,y*404./px.y,z)

func open(pic:String,cell:Rect2)->void:
	var px:Vector2=art.tex(pic).get_size()
	var a=cell.position*GRID/px
	var b=cell.end*GRID/px
	life.hole(pic,a.x,a.y,b.x,b.y)


func niche(pic:String,cell:Rect2,recess:float,skin:=STEEL,tone:=Color(.67,.65,.71),jamb:=STEEL,lit:=Color(.44,.43,.48))->void:
	# Match the backplate to the cut. Bevelled reveals close all four sides
	# at oblique views, including when a conversation tightens the lens.
	open(pic,cell)
	var a=coord(pic,cell.position.x,cell.position.y)
	var b=coord(pic,cell.end.x,cell.end.y)
	var x0=a.x-.02
	var x1=b.x+.02
	var y0=maxf(-.027,b.y-.025)
	var y1=a.y+.025
	var dz=Vector3(0.,0.,-recess)
	var tl=Vector3(x0,y1,.003)
	var tr=Vector3(x1,y1,.003)
	var bl=Vector3(x0,y0,.003)
	var br=Vector3(x1,y0,.003)
	face("joinery",skin,tl+dz,tr+dz,br+dz,bl+dz,tone)
	face("joinery",jamb,tl,tl+dz,bl+dz,bl,lit)
	face("joinery",jamb,tr+dz,tr,br,br+dz,lit*.78)
	face("joinery",jamb,tl,tr,tr+dz,tl+dz,lit*.69)
	face("joinery",jamb,bl+dz,br+dz,br,bl,lit*1.46)

func clean(pic:String,cell:Rect2,tone:=Color(.83,.84,.93),skin:=STEEL)->void:
	# Flush replacement for service walls and short backing panels.
	open(pic,cell)
	var a=coord(pic,cell.position.x,cell.position.y)
	var b=coord(pic,cell.end.x,cell.end.y)
	fascia("joinery",skin,(a.x+b.x)*.5,b.y-.04,b.x-a.x+.12,a.y-b.y+.09,-.027,tone)

func cut(label:String,pic:String,cell:Rect2,base:Vector3,h:float,ink:=Color.WHITE,mode:=0,rank:=0)->MeshInstance3D:
	var obj=mount(pic,cell,base,h,mode,ink,rank,part)
	obj.name=label
	if mode in [0,8,15] and ink.a>=.997 and pic!="fixtures":
		var mat:ShaderMaterial=obj.material_override
		var seed=mat.get_shader_parameter("seed")
		var cell_uv=mat.get_shader_parameter("crop")
		mat.shader=preload("res://afterrain/world/props.gdshader")
		mat.set_shader_parameter("seed",seed)
		mat.set_shader_parameter("crop",cell_uv)
		mat.set_shader_parameter("mode",mode)
		mat.set_shader_parameter("atlas",art.tex(pic))
		mat.set_shader_parameter("ink",ink)
	return obj

func industrial(key:String,x:float,y:float,z:float,h:float,ink:=Color.WHITE)->MeshInstance3D:
	return cut(key,"plantroom",FACTORY[key],Vector3(x,y,z),h,ink)

func lamp(x:float,y:float,z:float,h:float,color:=Color(1.,.54,.19,.38))->void:
	industrial("Bulkhead",x,y,z,h)
	var flare=bounce(x,y+h*.52,z+.053,h*2.12,h*2.206,color)
	setpiece.lamps.append([flare,x*2.383,1.28+.154*sin(x),.65])

func pipe(a:Vector3,b:Vector3,r:float,base:Color,gleam:Color,rings:=true)->void:
	# Faceted pipe with a slim travelling highlight. The end collars and
	# mounting brackets make the depth legible on long horizontal runs.
	var axis=(b-a).normalized()
	var u=axis.cross(Vector3.BACK)
	if u.length_squared()<.01:u=axis.cross(Vector3.UP)
	u=u.normalized()
	var v=u.cross(axis).normalized()
	for j in 12:
		var angle=TAU*j/12.
		var da=u*cos(angle)+v*sin(angle)
		var db=u*cos(angle+TAU/12.)+v*sin(angle+TAU/12.)
		var n=verts.size()
		var lit=clampf((da+db).normalized().dot(Vector3(-.38,.694,.608)),.0,1.)
		var shade_c=base.lerp(gleam,.06+lit*lit*.91)
		for pos in [a+r*da,b+r*da,b+r*db,a+r*db]:
			verts.append(pos)
			colors.append(shade_c)
		for k in [0,1,2,0,2,3]:indices.append(n+k)
	if rings:
		var l=a.distance_to(b)
		for pos in [a.lerp(b,.087),a.lerp(b,.91)]:
			var span=minf(r*.47,l*.067)
			pipe(pos-axis*span,pos+axis*span,r*1.18,base.darkened(.23),gleam.lightened(.05),false)

func street_prop(key:String,x:float,y:float,z:float,h:float,ink:=Color.WHITE,mode:=0)->MeshInstance3D:
	return cut(key,"arcadeset",ARCADE[key],Vector3(x,y,z),h,ink,mode)

func room_prop(key:String,x:float,y:float,z:float,h:float,ink:=Color.WHITE,mode:=0)->MeshInstance3D:
	return cut(key,"lodgings",ROOM[key],Vector3(x,y,z),h,ink,mode)

func ivy(x:float,y:float,z:float,h:float,ink:=Color.WHITE)->MeshInstance3D:
	var obj=room_prop("Ivy",x,y-.469*h,z,h,ink,15)
	obj.material_override.set_shader_parameter("strength",.46)
	return obj

func backfill(pic:String,cell:Rect2,skin:Rect2,z:float,ink:=Color.WHITE)->void:
	open(pic,cell)
	var a=coord(pic,cell.position.x,cell.position.y)
	var b=coord(pic,cell.end.x,cell.end.y)
	var w=b.x-a.x
	var h=a.y-b.y
	var skirt=absf(z)*.53+.037
	fascia("plaster",skin,(a.x+b.x)*.5,b.y-skirt,w+skirt*2.,h+2.*skirt,z,ink)
	for side in [-1.,1.]:
		var px=(b.x+a.x+side*(w+.038))*.5
		block(Vector3(px,(a.y+b.y)*.5,z*.5),Vector3(.048,h+.025,absf(z)+.043),IRON)

func detail(key:String,x:float,y:float,z:float,h:float,ink:=Color.WHITE,mode:=0)->MeshInstance3D:
	return cut(key,"supper",FIXTURES[key],Vector3(x,y,z),h,ink,mode)

func fitting(key:String,x:float,y:float,z:float,h:float,ink:=Color.WHITE,mode:=0)->MeshInstance3D:
	var src=setpiece.PROPS[key]
	return cut(key.capitalize(),src[0],src[1],Vector3(x,y,z),h,ink,mode)

func contact(x:float,y:float,z:float,w:float,depth:float,alpha:=.84)->void:
	var q=glow(Vector3(x,y+.008,z),w,depth,Color(.009,.009,.023,alpha),-12,part)
	q.name="Occlusion"
	q.rotation.x=-PI*.5

func bounce(x:float,y:float,z:float,w:float,h:float,c:Color)->MeshInstance3D:
	return glow(Vector3(x,y,z),w,h,c,1,part)

func pool(x:float,z:float,w:float,h:float,c:Color)->void:
	floorlight(Vector3(x,.019,z),w,h,c,part)

func hang(key:String,x:float,y:float,z:float,h:float,amount:float,rate:float,ink:=Color.WHITE)->Node3D:
	var hub=group(key.capitalize()+"Hook",Vector3(x,y,z),part)
	var item=setpiece.PROPS[key]
	mount(item[0],item[1],Vector3(0.,-h,0.),h,8 if key=="cloth" else 0,ink,2,hub)
	motions.append([hub,.0,amount,rate,x*1.82])
	if key=="lantern":
		var aura=glow(Vector3(0.,-h*.52,.029),h*2.11,h*1.86,Color(1.,.36,.061,.49),3,hub)
		setpiece.lamps.append([aura,x,.41,.61])
		glow(Vector3(0.,-h*.47,.032),h*.69,h*.51,Color(1.,.79,.37,.28),4,hub)
	return hub

func vent(x:float,y:float,z:float,h:float,rate:float,ink:=Color(.93,.92,.97))->void:
	# Recessed rotor, back box, feet and freestanding condenser shell.
	var p=Vector3(x-.192*h,y+.468*h,z)
	var depth=maxf(.12,z-.07)
	solid("joinery",SHUTTER,x-.1*h,y+.11*h,h*.94,h*.78,.014,depth,Color(.46,.47,.58))
	var v=effect(p+Vector3(0.,0.,.019),Vector2.ONE*h*.592,10,Color(.46,.5,.52,1.),1,part)
	v.material_override.set_shader_parameter("strength",rate)
	fitting("condenser",x,y,z,h,ink)
	effect(p+Vector3(0.,0.,.039),Vector2.ONE*h*.618,21,Color(.645,.685,.733,.88),2,part)
	for i in [-1.,1.]:
		var f=Vector3(x+(-.10+i*.37)*h,y+.022,z*.54)
		block(f,Vector3(.066,.05,z+.04),EDGE)
		bar(f+Vector3.BACK*z*.29,Vector3(f.x,y-.16,.013),.038,IRON)
	var pipe=Vector3(x+.526*h,y+.318*h,z-.10)
	bar(pipe,pipe+Vector3.RIGHT*.134,.053,Color("714031"))
	bar(pipe+Vector3.RIGHT*.134,Vector3(pipe.x+.134,y-.084,.015),.051,Color("67382c"))
	setpiece.ventilators.append(p)

# A traced silhouette retains the original illustrative details without a
# rectangular patch containing the old surroundings. The UVs stay attached to
# the vertices, so lateral motion exposes the finished surface behind them.
func shard(pic:String,outline:Array,z:float,ink:=Color.WHITE,shift:=Vector3.ZERO)->void:
	var points=PackedVector2Array()
	for i in range(0,outline.size(),2):points.append(Vector2(outline[i],outline[i+1]))
	var triangles=Geometry2D.triangulate_polygon(points)
	assert(not triangles.is_empty(),pic+" invalid contour "+str(outline[0]))
	var dim:Vector2=art.tex(pic).get_size()
	var data=surface_data(pic)
	var start_idx:int=data[0].size()
	for pt in points:
		data[0].append(coord(pic,pt.x,pt.y,z)+shift)
		data[1].append(pt/dim)
		data[2].append(ink)
	for j in triangles:data[3].append(start_idx+j)

func crt(pic:String,cell:Rect2,x:float,y:float,w:float,h:float,z:float)->MeshInstance3D:
	var dim:Vector2=art.tex(pic).get_size()
	var panel=plate(pic,Vector3(x,y+h*.5,z),Vector2(w,h),Rect2(cell.position/dim,cell.size/dim),12,Color.WHITE,0,part)
	bounce(x,y+h*.5,z+.02,w*2.2,h*1.81,Color(.12,.94,.96,.18))
	return panel


func reflect_prop(obj:MeshInstance3D,amount:=.31,wet:=1.)->void:
	var p=obj.position
	var size:Vector2=obj.mesh.size*Vector2(obj.scale.x,obj.scale.y)
	var m:ShaderMaterial=obj.material_override
	var material=ShaderMaterial.new()
	material.shader=preload("res://afterrain/world/bounce.gdshader")
	material.set_shader_parameter("atlas",m.get_shader_parameter("atlas"))
	material.set_shader_parameter("uv_cell",m.get_shader_parameter("crop"))
	material.set_shader_parameter("measure",size)
	material.set_shader_parameter("foot",Vector2(p.x,p.z))
	material.set_shader_parameter("tint",m.get_shader_parameter("ink"))
	material.set_shader_parameter("amount",amount)
	material.set_shader_parameter("ripple",wet)
	material.render_priority=-14
	moving_materials.append(material)
	var node=MeshInstance3D.new()
	node.name="SpecularReturn"
	node.mesh=QuadMesh.new()
	node.mesh.size=Vector2(size.x+3.9,minf(5.8,size.y*6.6))
	node.rotation.x=-PI*.5
	node.position=Vector3(p.x,.012,p.z+node.mesh.size.y*.5-.01)
	node.material_override=material
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	part.add_child(node)
