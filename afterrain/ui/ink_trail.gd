extends RefCounted
# Draw the same joint history in a moving world camera or in the isolated
# orthographic demonstration. Nothing here depends on the campaign clock.
const WHITE=Color("fff9e8")

static func glint(canvas:CanvasItem,p:Vector2,r:float,c:Color)->void:
	if r<=.2:return
	for j in 6:
		var q=1.-j*.152
		canvas.draw_circle(p,r*q,Color(c,c.a*(.074+.044*j)))

static func draw_needle(canvas:CanvasItem,base:Vector2,tip:Vector2,width:float,ink:Color)->void:
	if width<.04 or tip.distance_squared_to(base)<.09:return
	var n=base.direction_to(tip).orthogonal()*width*.5
	var p=base.lerp(tip,.217)
	var points=PackedVector2Array([base,p+n,tip,p-n])
	RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(),PackedInt32Array([0,1,2,0,2,3]),points,PackedColorArray([Color(ink,ink.a*.18),ink,Color(ink,ink.a*.72),ink]))

static func sword_motion(canvas:CanvasItem,paths:Array,s,t:float,trail_hue:Color,signature:int,motion:bool)->void:
	# Both edges are histories of real joints. Smooth in screen space so a
	# moving camera, changes of direction and foreshortening affect them alike.
	for lane_index in paths.size():
		var list=paths[lane_index]
		var glow_color=Color("ff6755") if signature==2 and lane_index==1 else trail_hue
		var flourish=signature>=0 and motion
		if list.size()<2:continue
		var last:int=list.size()-1
		var fade=1.-smoothstep(.018,.119,t-list.back()[2])
		if fade<=.001:continue
		var vertices=PackedVector2Array()
		var rail=PackedVector2Array()
		var fray=PackedVector2Array()
		var sheen=PackedColorArray()
		var idx=PackedInt32Array()
		var colors=PackedColorArray()
		var tips=PackedVector2Array()
		var wrists=PackedVector2Array()
		for q in list:
			tips.append(s.project(q[0]))
			wrists.append(s.project(q[1]))
		var head_speed=clampf(tips[last].distance_to(tips[last-1])/42.,.32,1.)
		for i in last:
			var before=maxi(0,i-1)
			var after=mini(last,i+2)
			var pieces=clampi(ceili(tips[i].distance_to(tips[i+1])*.117),2,9)
			for j in range(0 if i==0 else 1,pieces+1):
				var k=j/float(pieces)
				var end=tips[i].cubic_interpolate(tips[i+1],tips[before],tips[after],k)
				var fist=wrists[i].cubic_interpolate(wrists[i+1],wrists[before],wrists[after],k)
				var age=t-lerpf(list[i][2],list[i+1][2],k)
				var taper=smoothstep(.0,1.6,i+k)
				var a=taper*fade*clampf(1.-age/.119,0.,1.)
				var edge=end.direction_to(fist)
				var width=end.distance_to(fist)*(.078+(.81 if flourish else .63)*a)*taper
				var l=vertices.size()
				var core=(.43+(1.58 if flourish else 1.02)*a)*taper
				if flourish:
					var split=(i+k)/float(last)
					var span=sin(split*PI)
					rail.append(end-edge*(3.1+span*(7.3 if signature==2 else 4.44)))
					fray.append(end+edge*(core+width*(.22+.106*span)))
					sheen.append(Color(glow_color.lerp(WHITE,.47),fade*taper*span*.82))
				# Feathered outside, hot filament, translucent wash, transparent heel.
				vertices.append(end-edge*(core+2.7))
				vertices.append(end-edge*core)
				vertices.append(end+edge*core)
				vertices.append(end+edge*(core+width*.19))
				vertices.append(end+edge*(core+width))
				colors.append(Color(glow_color,.0))
				colors.append(Color(glow_color.lerp(WHITE,.36),.82*a))
				colors.append(Color(WHITE,.99*a))
				colors.append(Color(glow_color,.56*a))
				colors.append(Color(glow_color,.0))
				if l>0:
					for n in range(l,l+4):
						idx.append_array(PackedInt32Array([n-5,n-4,n,n-4,n+1,n]))
		RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(),idx,vertices,colors)
		if flourish and rail.size()>1:
			canvas.draw_polyline_colors(rail,sheen,1.7 if signature==2 else 1.03,true)
			canvas.draw_polyline_colors(fray,sheen,1.13,true)
		var focus=fade*head_speed
		if focus>.05:
			glint(canvas,tips[last],(8.+focus*9.),Color(glow_color,.48*focus))
			if flourish:
				var tangent=tips[last-1].direction_to(tips[last])
				var edge_dir=wrists[last].direction_to(tips[last])
				draw_needle(canvas,tips[last]-edge_dir*38.,tips[last]+edge_dir*7.,3.4*focus,Color(WHITE,.95*focus))
				draw_needle(canvas,tips[last]-tangent*12.,tips[last]+tangent*6.,1.91*focus,Color(glow_color,.92*focus))
			else:canvas.draw_circle(tips[last],.7+1.42*focus,Color(WHITE,focus),true,-1.,true)

