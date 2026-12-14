@tool
extends MeshInstance3D

## Metres in the XZ plane. The service entrance and building plinths sit at 0.19 m.
const HEIGHT := 0.19
const CROSSINGS := [Vector2(-5.35, 0), Vector2(5.5, -18), Vector2(5.5, 18)]
const HALF_CUT := 0.96
const WING := 0.64
const SLAB := 1
const KERB := 2
const GRATE := 3
const STRIPES := 4

class Section:
	var edge: Vector2
	var normal: Vector2
	var back: Vector2
	var distance := 0.0
	var cut := 0.0

var surface := SurfaceTool.new()
var collision_faces := PackedVector3Array()

func _ready() -> void:
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Each inner loop runs between the asphalt and one building parcel.
	ring(Rect2(-12.70,-16.70,25.4,15.08), Rect2(-11,-15,22,11), 1.30, false)
	ring(Rect2(-12.70,1.62,25.4,15.08), Rect2(-11,4,22,11), 1.30, false)
	# The back edge of the outside walk meets the district boundary.
	ring(Rect2(-15.30,-19.30,30.6,38.6), Rect2(-17,-21,34,42), 2.25, true)
	for c: Vector2 in CROSSINGS:
		var reach := 1.62 if c.y == 0 else 1.30
		var a := Vector3(c.x-.88,.005,c.y-reach+.08)
		var b := Vector3(c.x+.88,.005,c.y-reach+.08)
		var d := Vector3(a.x,a.y,c.y+reach-.08)
		var e := Vector3(b.x,b.y,d.z)
		quad(a,b,e,d,0,1,0,1,STRIPES,0,0)
	surface.index()
	mesh = surface.commit()
	var shape := ConcavePolygonShape3D.new()
	shape.set_faces(collision_faces)
	$WalkSurface/Shape.shape = shape

func ring(curb: Rect2, back: Rect2, radius: float, outside: bool) -> void:
	var corners := rect_corners(curb)
	var backs := rect_corners(back)
	var sections: Array[Section] = []
	var sign_dir := -1.0 if outside else 1.0
	for i in 4:
		var j := (i+1)%4
		var t := (corners[j]-corners[i]).normalized()
		var n := Vector2(-t.y,t.x)
		var start := corners[i]+t*radius
		var finish := corners[j]-t*radius
		var length_m := start.distance_to(finish)
		var stops: Array[float] = [0.0,length_m]
		if absf(t.x) > .5:
			for c: Vector2 in CROSSINGS:
				if absf(start.y-c.y) > 1.7: continue
				for offset: float in [-HALF_CUT-WING,-HALF_CUT,HALF_CUT,HALF_CUT+WING]:
					stops.append((c.x+offset-start.x)*t.x)
		stops.sort()
		for along in stops:
			var edge := start+t*along
			append_section(sections,edge,n*sign_dir,backs[i].lerp(backs[j],along/length_m))
		var center := finish+n*radius
		for step in range(1,9):
			var radial := (-n).rotated(PI*.5*step/8.0)
			append_section(sections,center+radius*radial,-radial*sign_dir,backs[j])
	# Last arc ends at the first station. Its duplicate closes the UV seam.
	for i in range(sections.size()-1):
		var a := sections[i]
		var b := sections[i+1]
		var depths := [-.21,0.0,.22,.32,.63,.96]
		for row in depths.size():
			var back_row := row == depths.size()-1
			var lo: float = depths[row]
			var hi: float = 1.7 if back_row else depths[row+1]
			var kind := GRATE if row == 0 else (KERB if row<=2 else SLAB)
			var v0 := at_depth(a,lo,false)
			var v1 := at_depth(b,lo,false)
			var v2 := at_depth(b,hi,back_row)
			var v3 := at_depth(a,hi,back_row)
			if outside:
				quad(v1,v0,v3,v2,b.distance,a.distance,lo,hi,kind,b.cut,a.cut)
			else:
				quad(v0,v1,v2,v3,a.distance,b.distance,lo,hi,kind,a.cut,b.cut)

func rect_corners(rect: Rect2) -> PackedVector2Array:
	return PackedVector2Array([rect.position,Vector2(rect.end.x,rect.position.y),
		rect.end,Vector2(rect.position.x,rect.end.y)])

func append_section(points: Array[Section], edge: Vector2, n: Vector2, back: Vector2) -> void:
	# Skip the shared station between an arc and the next straight.
	var last := points.back() as Section if not points.is_empty() else null
	if last and last.edge.distance_squared_to(edge)<.000001: return
	var s := Section.new()
	s.edge=edge
	s.normal=n
	s.back=back
	if last: s.distance = last.distance+last.edge.distance_to(edge)
	for c: Vector2 in CROSSINGS:
		if absf(edge.y-c.y)<1.7:
			s.cut=maxf(s.cut,1.0-clampf((absf(edge.x-c.x)-HALF_CUT)/WING,0,1))
	points.append(s)

func at_depth(s: Section, depth: float, back_row: bool) -> Vector3:
	var xz := s.back if back_row else s.edge+s.normal*depth
	var lip := clampf(depth/.22,0,1)
	var ramp := clampf(depth/.96,0,1)
	var y := lerpf(.008,HEIGHT,lerpf(lip,ramp,s.cut))
	return Vector3(xz.x,y,xz.y)

func quad(a: Vector3,b: Vector3,c: Vector3,d: Vector3,u0: float,u1: float,
		v0: float,v1: float,kind: int,cut0: float,cut1: float) -> void:
	var vertices := [a,b,c,d]
	var uv := [Vector2(u0,v0),Vector2(u1,v0),Vector2(u1,v1),Vector2(u0,v1)]
	var cuts := [cut0,cut1,cut1,cut0]
	for tri in [[0,1,2],[0,2,3]]:
		var p: Vector3 = vertices[tri[0]]
		var q: Vector3 = vertices[tri[1]]
		var r: Vector3 = vertices[tri[2]]
		var normal := (r-p).cross(q-p)
		if normal.length_squared()<1e-10: continue # collapsed back edge at a square corner
		normal=normal.normalized()
		for k: int in tri:
			surface.set_normal(normal)
			surface.set_uv(uv[k])
			surface.set_uv2(Vector2(kind,cuts[k]))
			surface.add_vertex(vertices[k])
			if kind != STRIPES: collision_faces.append(vertices[k])
