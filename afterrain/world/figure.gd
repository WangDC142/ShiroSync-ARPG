extends Node3D

const SHADER=preload("res://afterrain/world/figure.gdshader")
const CAST=preload("res://afterrain/world/cast.gdshader")
var projection:MeshInstance3D
var projected:ShaderMaterial
var shadow_frame:=""
var shadow_flip:=false
var bounds:=Vector2(-86.,86.)
const SHADOW=preload("res://afterrain/world/shadow.gdshader")
var art
var body: MeshInstance3D
var mat: ShaderMaterial
var reflected: MeshInstance3D
var pool_mat: ShaderMaterial
var shadow: MeshInstance3D
var shade_mat: ShaderMaterial
var picture := ""
var height := 0.0
var feet := 0.0
var mirror := false
var ground := 0.0
var factor := 1.0
var tint := Color.WHITE
var wet := false
var priority := 0
var rig
var alpha_value:=1.
var current_light:=Color(1,1,1,0)

func _init(bank=null, on_wet := false, radius := .68, order := 0) -> void:
	art=bank
	wet=on_wet
	priority=order
	mat=material(SHADER,order)
	body=quad("Silhouette",mat)
	if radius>0.0:
		shade_mat=material(SHADOW,-20)
		shadow=quad("Contact",shade_mat)
		shadow.mesh.size=Vector2(radius*1.47,radius*.66)
		shadow.rotation.x=-PI*.5
	if wet:
		pool_mat=material(SHADER,-21)
		pool_mat.set_shader_parameter("reflection",true)
		reflected=quad("Ripple",pool_mat)
		reflected.rotation.x=-PI*.5

func material(shader: Shader,order: int) -> ShaderMaterial:
	var m=ShaderMaterial.new()
	m.shader=shader
	m.render_priority=order
	return m

func quad(label: String, m: ShaderMaterial) -> MeshInstance3D:
	var q=MeshInstance3D.new()
	q.name=label
	q.mesh=QuadMesh.new()
	q.material_override=m
	q.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(q)
	return q

func use_rig(r)->void:
	if rig==r and r.visible: return
	if rig!=null:rig.visible=false
	rig=r
	r.visible=true
	r.rig_mat.set_shader_parameter("tint",tint)
	r.rig_mat.set_shader_parameter("pulse",current_light)
	r.opacity(alpha_value)
	body.visible=false
	if wet:reflected.visible=false

func set_tint(color: Color) -> void:
	tint=color
	if rig!=null:rig.rig_mat.set_shader_parameter("tint",color)
	mat.set_shader_parameter("light_tint",color)
	if wet: pool_mat.set_shader_parameter("light_tint",color)

func show_frame(id: String, h: float, flip := false) -> void:
	if rig!=null and rig.visible:
		rig.visible=false
		body.visible=true
		body.scale=Vector3.ONE
		body.rotation=Vector3.ZERO
		body.position.x=0.
		body.position.y=(feet-.5)*height
		if wet:
			reflected.visible=true
			reflected.scale=Vector3.ONE
			reflected.position.x=0.
	if picture==id and is_equal_approx(height,h) and mirror==flip: return
	var entry: Dictionary=art.cut(id)
	picture=id
	height=h
	mirror=flip
	feet=entry.sole/entry.size.y
	var w=h*entry.size.x/entry.size.y
	body.position.y=(feet-.5)*h
	body.mesh.size=Vector2(w,h)
	for m in [mat,pool_mat]:
		if m==null: continue
		m.set_shader_parameter("sheet",entry.source)
		m.set_shader_parameter("crop",entry.crop)
		m.set_shader_parameter("mirrored",flip)
		m.set_shader_parameter("baseline",feet)
		m.set_shader_parameter("pixel_grid",minf(entry.size.y,h*109.0))
	if wet:
		reflected.mesh.size=Vector2(w,h*1.32)
		reflected.position.z=h*.66

func light(color: Color, amount: float) -> void:
	current_light=Color(color,amount)
	mat.set_shader_parameter("pulse",current_light)
	if rig!=null:rig.rig_mat.set_shader_parameter("pulse",current_light)

func fade(alpha: float) -> void:
	alpha_value=alpha
	mat.set_shader_parameter("opacity",alpha)
	if rig!=null:rig.opacity(alpha)

func breathe(t: float, amount := 1.0) -> void:
	var k=1.+.006*amount*sin(t*2.54+position.x)
	body.scale.y=k
	body.position.y=(feet-.5)*height*k

func update_ground(seconds: float, floor_height := 0.) -> void:
	ground=floor_height
	var dist=position.y-floor_height
	if shadow:
		shadow.position.y=.012-dist
		shadow.scale.x=clampf(1.0-dist*.18,.2,1.)
		shadow.visible=dist<4.
	if wet:
		if rig!=null and rig.visible:
			rig.floor_update(seconds,dist)
			return
		reflected.visible=dist<.45
		reflected.position.y=.006-dist
		pool_mat.set_shader_parameter("seconds",seconds)


func illuminate(light_color:Color,ray:Vector2,level:float)->void:
	if not projection:
		projected=material(CAST,-13)
		projection=MeshInstance3D.new()
		projection.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		projection.name="Cast"
		projection.material_override=projected
		projection.custom_aabb=AABB(Vector3(-6.,-5.,-3.),Vector3(12.,9.,11.))
		add_child(projection)
	var lift=maxf(.0,position.y-ground)
	var show_rig:bool=rig!=null and rig.visible
	var target:ShaderMaterial=rig.rig_mat if show_rig else mat
	target.set_shader_parameter("borrowed",light_color)
	projection.visible=lift<2.7 and alpha_value>.023 and position.z>0.
	if not projection.visible:return
	if show_rig:
		if projection.mesh!=rig.mesh:
			projection.mesh=rig.mesh
			projected.set_shader_parameter("crop",Vector4(0.,0.,1.,1.))
			projected.set_shader_parameter("skin",rig.rig_mat.get_shader_parameter("atlas"))
			projected.set_shader_parameter("tailoring",rig.rig_mat.get_shader_parameter("tailoring"))
			projected.set_shader_parameter("mirrored",false)
			projected.set_shader_parameter("sole",0.)
			shadow_frame=""
	else:
		if picture.is_empty():
			projection.hide()
			return
		if projection.mesh!=body.mesh or shadow_frame!=picture or shadow_flip!=mirror:
			projection.mesh=body.mesh
			shadow_flip=mirror
			shadow_frame=picture
			var source:Dictionary=art.cut(picture)
			projected.set_shader_parameter("crop",source.crop)
			projected.set_shader_parameter("skin",source.source)
			projected.set_shader_parameter("mirrored",mirror)
			projected.set_shader_parameter("sole",(feet-.5)*height)
	projection.position.y=-lift
	projected.set_shader_parameter("flight",lift)
	projected.set_shader_parameter("ray",ray)
	projected.set_shader_parameter("limits",bounds)
	projected.set_shader_parameter("opacity",alpha_value*level*clampf(1.-lift*.37,0.,1.)*(.69 if show_rig else 1.))