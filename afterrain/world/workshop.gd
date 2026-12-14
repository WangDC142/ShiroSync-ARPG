extends Node3D

# Coordinates for tracing the painted elevations are given on a 985 x 404
# layout sheet, independently of the exported texture's native resolution.
const CARD=preload("res://afterrain/world/cutout.gdshader")
const GRID=Vector2(985.,404.)
var d
var s
var g
var art
var scene:String
var time:=0.
var moving_materials:Array=[]
var verts:=PackedVector3Array()
var colors:=PackedColorArray()
var indices:=PackedInt32Array()
var cuts:Dictionary={}
var shadows:Array=[]
var order:=0

func start(dist)->void:
	d=dist
	s=d.stage
	g=s.g
	art=d.art
	scene=d.scene

func group(id:String,pos:Vector3,parent:Node3D=null)->Node3D:
	var holder=Node3D.new()
	holder.name=id
	holder.position=pos
	(parent if parent else self).add_child(holder)
	return holder

func plate(pic:String,at:Vector3,size:Vector2,region:Rect2=Rect2(0,0,1,1),mode:=0,ink:=Color.WHITE,rank:=0,parent:Node3D=null)->MeshInstance3D:
	var q=MeshInstance3D.new()
	q.name=(pic.capitalize() if pic!="" else ("Layer%d"%mode)).replace(" ","")
	q.mesh=QuadMesh.new()
	q.mesh.size=size
	if mode in [8,15]:
		q.mesh.subdivide_width=13
		q.mesh.subdivide_depth=12
	var m=ShaderMaterial.new()
	m.shader=CARD
	if pic!="":m.set_shader_parameter("atlas",art.tex(pic))
	m.set_shader_parameter("ink",ink)
	m.set_shader_parameter("mode",mode)
	m.set_shader_parameter("world_size",size)
	m.set_shader_parameter("seed",fposmod(at.x*.93+at.y*4.93+order*.671,21.))
	m.set_shader_parameter("crop",Vector4(region.position.x,region.position.y,region.size.x,region.size.y))
	m.render_priority=rank
	q.material_override=m
	q.position=at
	q.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	(parent if parent else self).add_child(q)
	if mode not in [0,18,19]:moving_materials.append(m)
	order+=1
	return q

func effect(at:Vector3,size:Vector2,id:int,tint:Color,rank:=0,parent:Node3D=null)->MeshInstance3D:
	return plate("",at,size,Rect2(0,0,1,1),id,tint,rank,parent)

func glow(pos:Vector3,w:float,h:float,c:Color,rank:=1,parent:Node3D=null)->MeshInstance3D:
	return effect(pos,Vector2(w,h),4,c,rank,parent)

func floorlight(pos:Vector3,w:float,length:float,c:Color,parent:Node3D=null)->MeshInstance3D:
	var node=effect(pos,Vector2(w,length),6,c,-16,parent)
	node.rotation.x=-PI*.5
	return node

func shade(x:float,y:float,z:float,w:float,depth:float,alpha:=.72)->MeshInstance3D:
	var f=glow(Vector3(x,y,z),w,depth,Color(.008,.016,.033,alpha),-19)
	f.rotation.x=-PI*.5
	return f

func mount(pic:String,cell:Rect2,at:Vector3,zheight:float,kind:=0,tint:=Color.WHITE,rank:=0,parent:Node3D=null)->MeshInstance3D:
	var tex_size:Vector2=art.tex(pic).get_size()
	var uv=Rect2(cell.position/tex_size,cell.size/tex_size)
	var size=Vector2(zheight*cell.size.x/cell.size.y,zheight)
	return plate(pic,at+Vector3.UP*zheight*.5,size,uv,kind,tint,rank,parent)

func metric(id:String,x:float,y:float,z:=0.)->Vector3:
	var w:Array=d.fronts[id]
	return Vector3(w[1]+(x/GRID.x)*w[2],w[3]*(1.-y/(GRID.y*w[4]))+(w[5] if w.size()>5 else .0),z)

func painting(id:String,rect:Rect2,depth:float,kind:=0,tint:=Color.WHITE,rank:=0,parent:Node3D=null)->MeshInstance3D:
	var p1=metric(id,rect.position.x,rect.position.y,depth)
	var p2=metric(id,rect.end.x,rect.end.y,depth)
	var center=(p1+p2)*.5
	var size=Vector2(p2.x-p1.x,p1.y-p2.y)
	return plate(id,center,size,Rect2(rect.position/GRID,rect.size/GRID),kind,tint,rank,parent)

func mask(id:String)->Image:
	if not cuts.has(id):
		cuts[id]=Image.create(1970,808,false,Image.FORMAT_L8)
	return cuts[id]

func hole(id:String,x:float,y:float,r:float,b:float,cover:=false)->void:
	var im:Image=mask(id)
	var rect=Rect2i(roundi(2.*x),roundi(2.*y),roundi((r-x)*2.),roundi((b-y)*2.))
	rect=rect.intersection(Rect2i(0,0,1970,808))
	if rect.has_area(): im.fill_rect(rect,Color.BLACK if cover else Color.WHITE)

func polygon(id:String,points:Array,cover:=false)->void:
	# Scan-convert the architectural aperture once. It never runs per frame.
	var im:Image=mask(id)
	var verts2:Array[Vector2]=[]
	var low=808
	var high=0
	for i in range(0,points.size(),2):
		verts2.append(Vector2(points[i],points[i+1])*2.)
		low=mini(low,floori(points[i+1]*2.))
		high=maxi(high,ceili(points[i+1]*2.))
	var xs:Array[float]=[]
	for y in range(maxi(low,0),mini(high,808)):
		xs.clear()
		var h=y+.5
		for i in verts2.size():
			var a=verts2[i-1]
			var b=verts2[i]
			if (a.y<=h)==(b.y<=h):continue
			xs.append(a.x+(b.x-a.x)*(h-a.y)/(b.y-a.y))
		xs.sort()
		for j in range(0,xs.size()-1,2):
			var l=clampi(roundi(xs[j]),0,1969)
			var r=clampi(roundi(xs[j+1]),0,1970)
			if r>l: im.fill_rect(Rect2i(l,y,r-l,1),Color.BLACK if cover else Color.WHITE)

func open_walls()->void:
	for id in cuts:
		var material:ShaderMaterial=d.fronts[id][0].material_override
		material.set_shader_parameter("masking",true)
		material.set_shader_parameter("doorways",ImageTexture.create_from_image(cuts[id]))

func block(center:Vector3,size:Vector3,ink:Color,basis3:=Basis.IDENTITY)->void:
	# Static solid architecture is batched per room, with separate shading
	# on the side walls, soffit and top of every extrusion.
	var half=size*.5
	var p:Array[Vector3]=[]
	for i in 8:
		p.append(center+basis3*Vector3(half.x if i&1 else -half.x,half.y if i&2 else -half.y,half.z if i&4 else -half.z))
	var faces=[[4,5,7,6],[1,0,2,3],[0,4,6,2],[5,1,3,7],[6,7,3,2],[0,1,5,4]]
	var values=[1.,.38,.66,.78,1.19,.47]
	for k in faces.size():
		var c=Color(ink.r*values[k],ink.g*values[k],ink.b*values[k],1.)
		var n=verts.size()
		for j in faces[k]:
			verts.append(p[j])
			colors.append(c)
		for j in [0,1,2,0,2,3]:indices.append(n+j)

func bar(a:Vector3,b:Vector3,width:float,color:Color,thick:float=-1.)->void:
	var vec=b-a
	if vec.length_squared()<.000001:return
	var x=vec.normalized()
	var back=Vector3.BACK if absf(x.z)<.985 else Vector3.UP
	var y=back.cross(x).normalized()
	block((a+b)*.5,Vector3(vec.length(),width,thick if thick>0 else width),color,Basis(x,y,x.cross(y)))

func cable(a:Vector3,b:Vector3,drop:float,thick:float,c:Color=Color("111626"),n:=20)->void:
	var last=a
	for i in range(1,n+1):
		var k=float(i)/n
		var p=a.lerp(b,k)+Vector3.DOWN*(4.*drop*k*(1.-k))
		bar(last,p,thick,c)
		last=p

func bake(parent:Node3D=null)->MeshInstance3D:
	if verts.is_empty():return null
	var surface=[]
	surface.resize(Mesh.ARRAY_MAX)
	surface[Mesh.ARRAY_VERTEX]=verts
	surface[Mesh.ARRAY_COLOR]=colors
	surface[Mesh.ARRAY_INDEX]=indices
	var node=MeshInstance3D.new()
	node.name="SolidMillwork"
	node.mesh=ArrayMesh.new()
	node.mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,surface)
	var mat=StandardMaterial3D.new()
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	mat.vertex_color_use_as_albedo=true
	mat.vertex_color_is_srgb=true
	node.material_override=mat
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	(parent if parent else self).add_child(node)
	verts=PackedVector3Array()
	indices=PackedInt32Array()
	colors=PackedColorArray()
	return node

func advance(dt:float)->void:
	time+=dt
	for m in moving_materials:m.set_shader_parameter("clock",time)
