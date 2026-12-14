extends MeshInstance3D
# One indexed draw for all skinned cutouts, a second draw for a wet floor.
# The rig solves in three dimensions. Texture coordinates never change.
# Joint coordinates are right / down / toward camera in the model's local units.
const SKIN=preload("res://afterrain/world/joints.gdshader")
var bones:Dictionary={}
var bind:=PackedVector2Array()
var coords:=PackedVector3Array()
var coords_uv:=PackedVector2Array()
var hues:=PackedColorArray()
var faces:=PackedInt32Array()
var rig_mat:=ShaderMaterial.new()
var mirror_skin:ShaderMaterial
var water_copy:MeshInstance3D
var tile:=Vector2.ZERO
var tex_size:=Vector2.ONE
var scale_unit:=1.
var sole_y:=360.
var side:=1.
var ready_to_draw:=false
var actor
var origin_x:=0.
var revision:=0

func attach(a,texture:Texture2D,unit:float,sole:float)->void:
	actor=a
	a.add_child(self)
	scale_unit=unit
	sole_y=sole
	tex_size=texture.get_size()
	rig_mat.shader=SKIN
	rig_mat.render_priority=a.priority
	rig_mat.set_shader_parameter("atlas",texture)
	material_override=rig_mat
	cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb=AABB(Vector3(-5,-2,-3),Vector3(10,9,9))
	if a.wet:
		water_copy=MeshInstance3D.new()
		water_copy.name="LivingReflection"
		add_child(water_copy)
		water_copy.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		water_copy.custom_aabb=custom_aabb
		mirror_skin=rig_mat.duplicate()
		mirror_skin.render_priority=-21
		mirror_skin.set_shader_parameter("reflection",true)
		water_copy.material_override=mirror_skin
	visible=false

func change_texture(texture:Texture2D)->void:
	tex_size=texture.get_size()
	rig_mat.set_shader_parameter("atlas",texture)
	if mirror_skin:mirror_skin.set_shader_parameter("atlas",texture)

func clear_mesh()->void:
	ready_to_draw=false
	bones.clear()
	bind.clear()
	coords.clear()
	coords_uv.clear()
	hues.clear()
	faces.clear()
	mesh=null
	if water_copy: water_copy.mesh=null

func piece(id:String,a:Vector2,b:Vector2,outline:Array,shade:=Color.WHITE)->void:
	# Bind each vertex in the source bone's tangent / perpendicular frame.
	var perimeter=PackedVector2Array()
	var axis=a.direction_to(b)
	var normal=Vector2(-axis.y,axis.x)
	var start=coords.size()
	for k in range(0,outline.size(),2):
		var p=Vector2(outline[k],outline[k+1])
		perimeter.push_back(p)
		bind.push_back(Vector2((p-a).dot(axis)/a.distance_to(b),(p-a).dot(normal)))
		coords_uv.push_back((tile+p)/tex_size)
		coords.push_back(Vector3.ZERO)
		hues.push_back(shade)
	var tri=Geometry2D.triangulate_polygon(perimeter)
	if tri.is_empty(): push_error("Invalid rig outline "+id)
	for index in tri: faces.push_back(start+index)
	bones[id]=Vector2i(start,coords.size())

func joint(id:String,a:Vector3,b:Vector3,thickness:=1.)->void:
	var span:Vector2i=bones[id]
	var v=b-a
	var perp=Vector3(-v.y,v.x,0.).normalized()*thickness
	for k in range(span.x,span.y):
		var pt=a+v*bind[k].x+perp*bind[k].y
		coords[k]=Vector3((pt.x-origin_x)*side,sole_y-pt.y,pt.z)*scale_unit

func finish()->void:
	if not ready_to_draw:
		var arrays=[]
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX]=coords
		arrays[Mesh.ARRAY_TEX_UV]=coords_uv
		arrays[Mesh.ARRAY_COLOR]=hues
		arrays[Mesh.ARRAY_INDEX]=faces
		mesh=ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,[],{},Mesh.ARRAY_FLAG_USE_DYNAMIC_UPDATE)
		ready_to_draw=true
		if water_copy:water_copy.mesh=mesh
	else:
		mesh.surface_update_vertex_region(0,0,coords.to_byte_array())
	revision+=1
	actor.use_rig(self)

func floor_update(seconds:float,dist:float)->void:
	if not water_copy: return
	water_copy.visible=dist<.46
	water_copy.position.y=-dist
	mirror_skin.set_shader_parameter("seconds",seconds)

func opacity(value:float)->void:
	rig_mat.set_shader_parameter("opacity",value)
	if mirror_skin:mirror_skin.set_shader_parameter("opacity",value)


# Solve one hinged link in the plane spanned by the target axis and pole.
func solve(a:Vector3,b:Vector3,pole:Vector3,upper:float,lower:float)->Vector3:
	var axis=a.direction_to(b)
	if axis.length_squared()<.1:axis=Vector3.UP
	var d=clampf(a.distance_to(b),absf(upper-lower)+.01,upper+lower-.01)
	var x=(upper*upper-lower*lower+d*d)/(2.*d)
	var y=sqrt(maxf(.0,upper*upper-x*x))
	var lateral=pole-axis*pole.dot(axis)
	if lateral.length_squared()<.00001:lateral=axis.cross(Vector3.BACK if absf(axis.z)<.95 else Vector3.UP)
	return a+axis*x+lateral.normalized()*y

func panel(id:String,p1:Vector2,p2:Vector2,left:float,top:float,right:float,bottom:float,shade:=Color.WHITE)->void:
	piece(id,p1,p2,[left,top,right,top,right,bottom,left,bottom],shade)

func world_at(p:Vector3)->Vector3:
	return actor.position+Vector3((p.x-origin_x)*side,sole_y-p.y,p.z)*scale_unit