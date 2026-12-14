extends Control

const Design=preload("res://afterrain/core/district.gd")
const Body=preload("res://afterrain/font/NotoSansSC-500.ttf")
const Bold=preload("res://afterrain/font/NotoSansSC-900.ttf")
const Latin=preload("res://prologue/type/Rajdhani-SemiBold.ttf")
const INK=Color("08101c")
const BLACK=Color("050d17")
const DEEP=Color("070e19f5")
const BOX=Color("0b1724ed")
const FILL=Color("132532")
const OFF=Color("536c7e")
const GRID=Color("294253")
const FAINT=Color("8397a6")
const GRAY=Color("b0c3cb")
const CREAM=Color("f8f3e6")
const RED=Color("ff593b")
const CORAL=Color("ff775a")
const CYAN=Color("77f6e4")
const GOLD=Color("ffcb83")
const PINK=Color("ff5176")
const VIOLET=Color("adacff")
const CANVAS=Rect2(0,0,1280,720)
var g
var hit:Array=[]
var hover:=""
var mouse_position:=Vector2(-100,-100)
var shade:GradientTexture2D
var veil:GradientTexture2D
var border:GradientTexture2D
var foot:GradientTexture2D
var fog:GradientTexture2D
var grain:ImageTexture
var motes:PackedVector4Array=[]
var motion_rng=RandomNumberGenerator.new()
var text_widths:Dictionary={}
var t:=0.0

func connect_game(game)->void:
	g=game
	prepare_ink()
	shade=gradient([Color("040d19fa"), Color("08131fe9"),Color("08122072"),Color("08122000")],[0,.32,.70,1.],false)
	veil=gradient([Color("040b15e8"),Color("07142173"),Color("07142100")],[0.,.45,1.],true)
	border=gradient([Color("04111cf5"),Color("06111cbe"),Color("06111c00")],[0.,.54,1.],false)
	foot=gradient([Color("03081300"),Color("03081375"),Color("030813e0")],[0.,.45,1.],true)
	fog=gradient([Color("051120ff"), Color("0c1a28f2"),Color("122638eb")],[0.,.64,1.],false)
	motion_rng.seed=1749
	for j in 342:
		motes.append(Vector4(motion_rng.randf()*1360,motion_rng.randf()*755,motion_rng.randf(),motion_rng.randf()))
	var im=Image.create_empty(32,32,false,Image.FORMAT_RGBA8)
	for x in 32:
		for y in 32:
			im.set_pixel(x,y,Color(1.,1.,1.,motion_rng.randf()*.028))
	grain=ImageTexture.create_from_image(im)
	texture_repeat=CanvasItem.TEXTURE_REPEAT_ENABLED
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	queue_redraw()

func gradient(cols:Array, stops:Array, vertical:bool) -> GradientTexture2D:
	var ramp=Gradient.new()
	ramp.offsets=PackedFloat32Array(stops)
	ramp.colors=PackedColorArray(cols)
	var result=GradientTexture2D.new()
	result.gradient=ramp
	result.width=2 if vertical else 768
	result.height=768 if vertical else 2
	result.fill_from=Vector2.ZERO
	result.fill_to=Vector2.DOWN if vertical else Vector2.RIGHT
	return result

func mouse_at(pos:Vector2)->void:
	mouse_position=pos
	var now=hit_at(pos)
	if hover!=now:
		hover=now
		if hover.begins_with("pick_"):
			var k=hover.trim_prefix("pick_").to_int()
			if g.mode in ["title","pause","confirm","result","drill_score"] and k!=g.cursor:
				g.cursor=k
				g.snd("tick",-3.)
		if DisplayServer.get_name()!="headless":
			Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND if hover!="" else Input.CURSOR_ARROW)

func hit_at(pos:Vector2)->String:
	for i in range(hit.size()-1,-1,-1):
		var entry=hit[i]
		if entry[0].has_point(pos): return entry[1]
	return ""

func bind(r:Rect2, id:String)->void: hit.append([r,id])

func font_width(text:String,sz:int,font:Font=Body)->float:
	var key=str(font.get_instance_id())+"/"+str(sz)+"/"+text
	if not text_widths.has(key):
		if text_widths.size()>3200: text_widths.clear()
		text_widths[key]=font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x
	return text_widths[key]

func txt(x:float,y:float,value:String,sz:int=19,ink:Color=CREAM,font:Font=Body)->void:
	draw_string(font,Vector2(roundf(x),roundf(y)),value,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,ink)

func center(x:float,y:float,value:String,sz:int=19,ink:Color=CREAM,font:Font=Body)->void:
	txt(x-font_width(value,sz,font)*.5,y,value,sz,ink,font)

func right(x:float,y:float,value:String,sz:int=19,ink:Color=CREAM,font:Font=Body)->void:
	txt(x-font_width(value,sz,font),y,value,sz,ink,font)

func latin(x:float,y:float,value:String,sz:=16,ink:Color=GRAY)->void:
	txt(x,y,value,sz,ink,Latin)

func shadow_text(x:float,y:float,value:String,sz:int=19,ink:Color=CREAM,font:Font=Body)->void:
	draw_string_outline(font,Vector2(x,y),value,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,5,Color("050b16ca"))
	txt(x,y,value,sz,ink,font)

func paragraph(x:float,y:float,w:float,value:String,sz:int,ink:Color=CREAM,max_len:=-1,step:=0)->void:
	# Break against the final sentence to keep the typewriter from reflowing.
	var run=""
	var shown=0
	var leading=step if step>0 else roundi(sz*1.59)
	for i in value.length():
		var ch=value[i]
		var reserve=0.
		if i+1<value.length() and value[i+1] in "。！？……，、）》”」：；": reserve=sz
		if ch=="\n" or (font_width(run+ch,sz)+reserve>w and run.length()>0):
			txt(x,y,run if max_len<0 else run.left(clampi(max_len-shown,0,run.length())),sz,ink)
			shown+=run.length()
			y+=leading
			run=""
			if ch=="\n":
				shown+=1
				continue
		run+=ch
	if run!="": txt(x,y,run if max_len<0 else run.left(clampi(max_len-shown,0,run.length())),sz,ink)

func track(x:float,y:float,text:String,sz:int,spacing:float,ink:Color,font:Font=Latin)->float:
	for i in text.length():
		txt(x,y,text[i],sz,ink,font)
		x+=font_width(text[i],sz,font)+spacing
	return x

func rect(x:float,y:float,w:float,h:float,ink:Color)->void:
	draw_rect(Rect2(x,y,w,h),ink)

func rule(x:float,y:float,w:float,ink:Color=GRID,height:=1.)->void:
	rect(x,y,w,height,ink)

func arrow(x:float,y:float,size:float,ink:Color,dir:=1.)->void:
	var p=Vector2(x,y)
	draw_polyline(PackedVector2Array([p+Vector2(-size*.4*dir,-size*.62),p+Vector2(size*.24*dir,0),p+Vector2(-size*.4*dir,size*.62)]),ink,maxf(1.6,size*.21),true)

func kite(at:Vector2,r:float,ink:Color,thick:=1.75)->void:
	var v:PackedVector2Array=[at+Vector2.UP*r,at+Vector2.RIGHT*r,at+Vector2.DOWN*r,at+Vector2.LEFT*r,at+Vector2.UP*r]
	draw_polyline(v,ink,thick,true)

func stripe(x:float,y:float,w:float,h:float,ink:Color)->void:
	var pts=PackedVector2Array([Vector2(x+h*.29,y),Vector2(x+w+h*.29,y),Vector2(x+w,y+h),Vector2(x,y+h)])
	draw_colored_polygon(pts,ink)

func tex(id:String,r:Rect2,col:Color=Color.WHITE)->void:
	draw_texture_rect(g.art.tex(id),r,false,col)

func fit(id:String,r:Rect2,col:Color=Color.WHITE)->void:
	var size_img:Vector2=g.art.tex(id).get_size()
	var scale_img=minf(r.size.x/size_img.x,r.size.y/size_img.y)
	var d=size_img*scale_img
	tex(id,Rect2(r.get_center()-d*.5,d),col)

func item(i:int,x:float,y:float,w:float,c:Color=Color.WHITE)->void:
	var cells=[Rect2(18,0,444,444),Rect2(465,9,426,426),Rect2(904,22,422,422),Rect2(1340,19,432,432),Rect2(12,458,424,424),Rect2(450,453,437,433),Rect2(899,466,422,420),Rect2(1345,451,425,425)]
	draw_texture_rect_region(g.art.tex("carry"),Rect2(x,y,w,w),cells[i],c)

# Designed at 24 units and rasterized at 4x once on import.
const Symbols=preload("res://afterrain/ui/symbols.gd")
const VERMILION=Color("ff442d")
const IVORY=Color("fff8e9")
const SEA=Color("73f8e1")
const PAPER=Color("0a101c")
var spray:Texture2D
var dots:Texture2D
var previous_ui:=""
var previously_selected:=-1
var change_time:=-1.
var change_direction:=1.
var brush_phase:=.0
var cursor_y:=-500.
var mode_clock:=-1.
var visible_since:=-1.

func icon(id:String,x:float,y:float,diameter:float=24.,color:Color=IVORY)->void:
	if id.is_empty():return
	var dst=Rect2(roundf(x-diameter*.5),roundf(y-diameter*.5),diameter,diameter)
	draw_texture_rect_region(Symbols.SHEET,dst,Symbols.region(id),color,false,true)

func stamp(id:String,x:float,y:float,diameter:float,color:Color=IVORY)->void:
	icon(id,x+1.,y+1.65,diameter,Color(BLACK,.86*color.a))
	icon(id,x,y,diameter,color)

func prepare_ink()->void:
	# Dry edges are generated once; a highlight glides over the print on focus.
	var rand=RandomNumberGenerator.new()
	rand.seed=393818
	var m=Image.create_empty(832,140,false,Image.FORMAT_RGBA8)
	for j in 140:
		var v=j/139.
		var start=26.-v*24.+rand.randf_range(-6.,8.)
		var end=745.-v*34.+rand.randf_range(2.,48.)+19.*sin(v*34.)
		if j<10 or j>128:end-=rand.randf_range(20.,287.)
		if j<4 or j>135:start+=rand.randf_range(13.,391.)
		for i in range(maxi(0,int(start)),mini(int(end),832)):
			var edge=absf(v-.5)
			var opacity=1. if edge<.44 else clampf(1.03-(edge-.443)*12.+rand.randf_range(-.31,.22),.0,1.)
			if (i<74 or i>659) and rand.randf()<.004:opacity=.17
			if j>120 and i>482 and fposmod(j*3.43,7.)<1.73:opacity*=.41
			m.set_pixel(i,j,Color(1.,1.,1.,opacity))
	spray=ImageTexture.create_from_image(m)
	var d=Image.create_empty(480,480,false,Image.FORMAT_RGBA8)
	for y in 480:
		for x in 480:
			var uv=Vector2(x-240,y-240)/239.
			var a=clampf(1.-uv.length(),0.,1.)
			var dist=Vector2((x+4*(int(y/8.)%2))%8-4,y%8-4).length()
			if a>.01 and dist<2.87*a+.55:d.set_pixel(x,y,Color(1,1,1,clampf(2.87*a+.55-dist,.0,1.)))
	dots=ImageTexture.create_from_image(d)

func transitions()->void:
	if previous_ui!=g.mode or g.state_time<mode_clock-.002:
		previous_ui=g.mode
		previously_selected=-1
		cursor_y=-500.
		visible_since=t
	mode_clock=g.state_time
	var on:int=g.cursor
	match g.mode:
		"bag":on=g.tab*10+g.card
		"log":on=g.logged+g.log_focus*100
		"dialogue":on=g.line
		"patterns":on=g.drill.rehearsal.selected
		"drills":on=g.drill.kind
		"help":on=g.selection*100+g.cursor
	if on!=previously_selected:
		change_direction=1. if on>previously_selected else -1.
		previously_selected=on
		change_time=t
	brush_phase=smoothstep(0.,.128,t-change_time) if g.archive.prefs.motion else 1.

func arrival(duration:=.22)->float:
	return 1. if not g.archive.prefs.motion else 1.-pow(1.-clampf((t-visible_since+.016)/duration,0.,1.),3.)

func wave(rate:=1.,offset:=.0)->float:
	return sin(t*rate+offset) if g.archive.prefs.motion else .0

func wash(x:float,y:float,w:float,h:float,ink:Color,tilt:=.0)->void:
	draw_set_transform(Vector2(x+w*.5,y+h*.5),tilt)
	draw_texture_rect(spray,Rect2(-.547*w,-.55*h,w*1.094,h*1.10),false,ink)
	draw_set_transform_matrix(Transform2D.IDENTITY)

func halftone(p:Vector2,w:float,c:Color)->void:
	draw_texture_rect(dots,Rect2(p-Vector2.ONE*w*.5,Vector2.ONE*w),false,c)

func slab(p:Array,c:Color)->void:
	var points:=PackedVector2Array()
	for j in range(0,p.size(),2):points.append(Vector2(p[j],p[j+1]))
	draw_colored_polygon(points,c)

func stroke_line(x:float,y:float,width:float,col:Color,h:=3.,tilt:=-2.)->void:
	slab([x,y,x+width*.65,y+tilt-1.,x+width,y+tilt,x+width*.7,y+h+tilt,x+width*.2,y+h+1.],col)

func lean_text(x:float,y:float,value:String,sz:int,c:Color=IVORY,skew:=.115,angle:=-.022,font:Font=Bold)->void:
	var basis=Transform2D(Vector2.RIGHT.rotated(angle),Vector2(-skew,1.).rotated(angle),Vector2(x,y))
	draw_set_transform_matrix(basis)
	txt(0,0,value,sz,c,font)
	draw_set_transform_matrix(Transform2D.IDENTITY)

func keycap(x:float,y:float,label:String,ink:Color=IVORY,filled:=false,sz:=15)->float:
	var font:Font
	var ascii=true
	for n in label.length():
		if label.unicode_at(n)>127:ascii=false;break
	font=Latin if ascii else Body
	var w=maxf(24.,font_width(label,sz,font)+14.)
	var r=Rect2(roundf(x),roundf(y),w,23.)
	draw_rect(r,ink if filled else Color(PAPER,.67))
	if not filled:draw_rect(r,Color(ink,.62*ink.a),false,1.)
	center(r.get_center().x,y+17,label,sz,INK if filled else ink,font)
	return w

func shortcut(x:float,y:float,k:String,description:String,ink:=IVORY,focus:=false)->float:
	var w=keycap(x,y-12,k,ink,focus,16)
	txt(x+w+9.,y+6,description,16,ink)
	return w+9.+font_width(description,16)

func cost(x:float,y:float)->void:
	var n=str(int(g.v.credits))
	var w=font_width(n,31,Latin)
	icon("credits",x-w-52.,y-11.,25.,GOLD)
	right(x-31.,y,n,31,IVORY,Latin)
	right(x,y-2.,"CR",15,GOLD,Latin)

func button(r:Rect2,label:String,cmd:String,primary:=false,selected:=false,key:="",disabled:=false)->void:
	var hot=(cmd==hover and not g.uses_pad) or selected
	var active=(hot or primary) and not disabled
	var c=BLACK if active else FAINT if disabled else IVORY
	var p=r.get_center()
	if active:
		var shade_c=SEA if hot and not primary else IVORY if hot else VERMILION
		wash(r.position.x+4,r.position.y+1,r.size.x-7,r.size.y-2,shade_c,-.017)
		if shade_c==VERMILION:c=IVORY
		if hot:stroke_line(r.position.x+12.,r.end.y+2.,r.size.x*.73,VERMILION,2.,-4.)
	elif not disabled:
		stroke_line(r.position.x+10.,r.end.y-3.,r.size.x-17.,Color(GRAY,.39),1.)
	var sz=18
	var font:Font=Bold
	var w=font_width(label,sz,font)
	var k=maxf(22.,font_width(key,16,Latin)+14.) if not key.is_empty() else 0.
	if w+k+24.>r.size.x:sz=16;w=font_width(label,sz,font)
	var x=p.x-(w+k+(10. if k>0 else 0.))*.5
	if key!="":
		x+=keycap(x,p.y-11.5,key,c,active,16)+10.
	txt(x,p.y+sz*.35,label,sz,c,font)
	if not disabled:bind(r,cmd)

func meterwave(x:float,y:float,w:float,h:float,ink:Color,n:int=30,offset:=0.)->void:
	for j in n:
		var phase=t if g.archive.prefs.motion else .0
		var f=sin(j*2.77+phase*3.21+offset)*.31+.69*absf(sin(j*.29+phase*1.15))
		var r=maxf(2.,h*absf(f)*(.36+.64*sin(PI*j/float(n))))
		rect(x+j*w/n,y-r*.5,maxf(1.,w/n*.47),r,ink)

func key_name(text:String,pad:String)->String:
	return pad if g.uses_pad else text

func close_link(x:=1195.,y:=80.)->void:
	var k=hover=="back"
	if k:draw_circle(Vector2(x,y),21.,VERMILION,true,-1.,true)
	icon("close",x,y,27.,IVORY)
	bind(Rect2(x-25,y-25,50,50),"back")

func paper(blue:=false)->void:
	var c=Color("09101cf6") if not blue else Color("111224f8")
	rect(0,0,1280,720,c)
	var theme=Color("164952") if not blue else Color("433462")
	slab([726,0,1280,0,1280,720,865,720,598,585],Color(theme,.24))
	halftone(Vector2(1070,246),1020,Color("a6d5dc22"))
	draw_texture_rect(grain,CANVAS,true,Color(1.,1.,1.,.54))

func page_title(caption:String,symbol:String,x:=72.,y:=99.,size_title:=42)->void:
	var x0=x-22.*(1.-arrival())
	wash(x0-5,y-41,48,44,VERMILION,-.093)
	icon(symbol,x0+17,y-19,29,IVORY)
	lean_text(x0+58.,y,caption,size_title,IVORY,.097,-.032)

func on_screen_title(caption:String,en:String,sub:String="",show_cost:=false)->void:
	paper(en in ["CASE FILE","AUDIO TRANSCRIPT"])
	var symbol={"OPTIONS":"settings","CONTROLS":"pad","INVENTORY":"bag","CASE FILE":"case","AUDIO TRANSCRIPT":"tape","DISTRICT MAP":"map","SALVAGE":"shop","DISPATCH":"trainers"}.get(en,"new")
	page_title(caption,symbol)
	if show_cost:cost(1118.,91.)
	if sub!="":right(1126,90,sub,18,GRAY)
	close_link()

func footer(rows:Array,back_text:="返回",back_code:="back")->void:
	var x=71.
	for row in rows:
		x+=shortcut(x,669.,key_name(row[0],row[1]),row[2],GRAY)+32.
	if back_text!="":
		var label=key_name("ESC","B")
		var color=IVORY if hover!=back_code else SEA
		var bx=1205.-font_width(back_text,16)-maxf(24.,font_width(label,16,Latin)+14.)-9.
		shortcut(bx,669.,label,back_text,color)
		bind(Rect2(bx-12.,646.,1220.-bx,48.),back_code)

