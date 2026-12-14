extends "res://afterrain/ui/training.gd"

const PEOPLE={"律":"ritsu","悠":"haruka","露娜":"luna","绘茉":"ema","雷欧":"leo","军需官":"officer","江满":"man","余姨":"yu","周伯":"zhou","小白":"shiro","陌生来电":"phone"}
const NAMES={"律":"RITSU","悠":"HARUKA","露娜":"LUNA","绘茉":"EMA","雷欧":"LEO","军需官":"SUPPLY","江满":"JIANG MAN","余姨":"AUNT YU","周伯":"MR. ZHOU","小白":"SHIRO","麻团":"MATUAN","陌生来电":"UNKNOWN"}
const TINT={"律":CYAN,"悠":Color("8cbcff"),"绘茉":Color("faceec"),"露娜":VIOLET,"雷欧":GOLD,"江满":GOLD,"陌生来电":CORAL}

func _draw()->void:
	if g==null: return
	hit.clear()
	t=g.time
	transitions()
	match g.mode:
		"title": title_screen()
		"threshold": gate_screen()
		"transcript": read_transcript()
		"drills": training_screen()
		"patterns": pattern_screen()
		"drill_score": training_score()
		"pause": pause_menu()
		"settings": options()
		"confirm": confirm_box()
		"bag": inventory()
		"log": docket()
		"map": citymap()
		"help": controls()
		"tune": tune_panel()
		"radio": receiver_panel()
		"gift": workshop()
		"loadout": loadout()
		"dead": fallen()
		"coda": coda_screen()
		"result": results()
		"dialogue": dialogue()
		"play":
			if g.city.track: combat()
			else: field()
			if g.v.fight in ["","swarm"]: markers()
			if g.save_icon>0: autosave()
		"transit": transit()
	if g.notice_t>0 and g.mode in ["play","bag","loadout","map"]: toast()

func toast()->void:
	var msg:String=g.notice
	var w=font_width(msg,17)+78.
	var y=610. if g.mode=="play" else 76.
	var a=clampf(g.notice_t*5.,0.,1.)
	var x=640.-w*.5
	# Keep the map and kit columns readable even for long purchase messages.
	wash(x,y-19.,w+12.,39.,Color(BLACK,.94*a),-.012)
	icon("wave",x+24.,y,21.,Color(SEA,a))
	txt(x+45.,y+6.,msg,17,Color(IVORY,a))

func autosave()->void:
	var a=clampf(g.save_icon*3.3,0.,1.)
	var pos=Vector2(1230,605)
	stamp("save",pos.x,pos.y,17.,Color(IVORY,a))
	var ang=t*4.6 if g.archive.prefs.motion else .0
	draw_arc(pos,16.,ang,ang+3.8,30,Color(SEA,a),2.,true)

func field()->void:
	var place=Design.PLACES[g.v.room]
	var s=g.city
	var tips=g.archive.prefs.tips
	draw_texture_rect(veil,Rect2(0,0,1280,133),false)
	draw_texture_rect(foot,Rect2(0,608,1280,112),false,Color(1.,1.,1.,.81 if tips else .39))
	var intro=clampf(g.show_intro*2.3,0.,1.)
	var x=47.-(1.-arrival())*32.
	stamp("pin",x,49,21.,CYAN)
	shadow_text(x+20.,57,place[0],22,IVORY,Bold)
	if intro>.003:
		track(x+21,79,place[1],14,1.8,Color(CYAN,intro))
		stroke_line(x+20,63.,font_width(place[0],22,Bold)+32.,Color(VERMILION,intro),1.4,-5.)
	var p:Vector3=s.point(g.current_id())
	var h:Vector3=s.hero.position
	var dist=Vector2(p.x-h.x,p.z-h.z).length()
	var cmd:String=g.objective()
	var width=font_width(cmd,18)
	var m="%d m"%ceili(dist)
	var stop=1237.-(font_width(m,21,Latin)+16. if dist>1.92 else 0.)
	var accent=SEA if hover=="map" else GOLD
	stamp("flag",stop-width-24.,48.,21.,accent)
	shadow_text(stop-width,55.,cmd,18,IVORY)
	if dist>1.92:shadow_text(stop+16.,55.,m,21,accent,Latin)
	bind(Rect2(stop-width-48.,23.,1315.-stop+width,49),"map")
	if g.v.room=="street" and g.flag("letter") and not g.flag("delivery"):
		var sub="把留言交给周伯"
		var left=1237.-font_width(sub,16)
		stamp("radio",left-18.,84.,19.,SEA)
		shadow_text(left,90.,sub,16,SEA)
		bind(Rect2(left-41.,72.,1303.-left,35),"log")
	if tips:
		if g.v.room=="home" and not g.flag("brief"):
			var dx=44.
			for cue in [["W A S D","左摇杆","移动"],["SHIFT","RB","快跑"],["C","LS","扫描"]]:
				var w=shortcut(dx,671.,key_name(cue[0],cue[1]),cue[2])
				if cue[0]=="C":bind(Rect2(dx-7.,647.,w+16.,50.),"scan")
				dx+=w+31.
		else:
			var dx=43.
			for entry in [["scan","C","LS","扫描","scan"],["bag","I","Y","背包","pack"],["map","M","View","地图","map"]]:
				var lit=hover==entry[4]
				var ink=SEA if lit else IVORY
				stamp(entry[0],dx+10.,670.,22.,ink)
				var w=keycap(dx+29.,659.,key_name(entry[1],entry[2]),ink,lit,15)
				bind(Rect2(dx-10.,648.,w+53.,46),entry[4])
				if lit:shadow_text(dx,639.,entry[3],16.,ink)
				dx+=w+65.
	if g.v.room!="home":
		var count=Design.memories(g.v.flags)
		stamp("tape",1161,670.,25.,SEA if count or hover=="log" else IVORY)
		shadow_text(1185.,677.,"%d / 3"%count,22.,IVORY,Latin)
		if hover=="log":shadow_text(1151.,639.,"录音档案",16,SEA)
		bind(Rect2(1133,646,119,49),"log")

func markers()->void:
	var s=g.city
	var target:String=g.current_id()
	var near:String=s.highlighted
	var scans:bool=s.pulse_time>0.
	var hovered=Vector2.ZERO
	var prompts=[]
	for p in Design.SPOTS[s.room]:
		var id:String=p[0]
		if not s.visible_spot(id) or (g.v.fight=="swarm" and id!="fuse"):continue
		var active=id==target
		var focused=id==near
		var point:Vector3=s.point(id)
		var dx:float=absf(point.x-s.hero.position.x)
		# Interaction radii are on the walking lane. The marker belongs to the person.
		var partner:String=s.CONVERSATION.get(id,"")
		if s.decor.actors.has(partner):
			var body:Vector3=s.decor.actors[partner].position
			point.x=body.x
			point.z=body.z
		var pos:Vector2=s.project(point)
		if focused:pos.x=clampf(pos.x,42.,1238.)
		if pos.x<23. or pos.x>1257.:
			if active and not s.track:
				var dir=-1. if pos.x<640. else 1.
				var x=(32. if dir<0 else 1248.)+wave(4.)*2.4
				stamp("next" if dir>0 else "back",x,349.,26.,GOLD)
			continue
		if not active and not focused and not scans and (dx>4.5 or not g.archive.prefs.tips):continue
		if id=="archive" and not g.flag("notice") and not focused and not scans:continue
		if id=="fuse" and absf(point.x-s.hero.position.x)>4.9 and not scans:continue
		var ink=GOLD if active else SEA if id in ["ticket","fuse","soup","dream"] or (id=="scrap" and g.flag("letter") and not g.flag("delivery")) else IVORY
		pos.y=clampf(pos.y-27.+wave(2.65,point.x)*2.,129.,505.)
		var symbol=LANDMARK.get(id,"inspect")
		if focused:
			hovered=pos
			continue
		var size=15.5 if active or scans else 12.5
		draw_circle(pos,size,Color(BLACK,.87),true,-1.,true)
		if active:draw_arc(pos,size+2.,-.65,4.55,30,GOLD,1.86,true)
		icon(symbol,pos.x,pos.y,20. if active or scans else 16.5,ink)
		if scans:
			var label:String=SHORT.get(id,s.label(id))
			var w=font_width(label,16.)
			prompts.append([clampf(pos.x-w*.5,19.,1260.-w),pos.y-26.,label,ink])
	for row in prompts:shadow_text(row[0],row[1],row[2],16,row[3])
	if hovered!=Vector2.ZERO:
		var label:String=s.label(near)
		var w=font_width(label,17,Bold)+73.
		var x=clampf(hovered.x-w*.5,29.,1251.-w)
		var y=hovered.y-32.
		var accent=GOLD if near==target else SEA
		wash(x-3,y-19,w+15.,41.,Color(BLACK,.96),-.034)
		keycap(x+10.,y-10.,key_name("F","B" if s.track else "A"),accent,true,17)
		txt(x+45.,y+7.,label,17,IVORY,Bold)
		var q=hovered.x
		slab([q-6.,y+24.,q+6.,y+24.,q,y+30.5],accent)
		bind(Rect2(x-3.,y-25.,w+5.,57.),"ok")

func dialogue()->void:
	var pair:Array=g.story[mini(g.line,g.story.size()-1)]
	var who:String=pair[0]
	var line:String=pair[1]
	var tone:Color=TINT.get(who,CYAN)
	var portrait_id:String=PEOPLE.get(who,"file")
	var alt=g.sequence in ["brief","phase","crisis","wake_full","end","end_full","debrief","soup","luna","haruka","ema","chip"]
	var slide=(1.-brush_phase)*22.
	draw_texture_rect(foot,Rect2(0,347,1280,373),false)
	draw_texture_rect(foot,Rect2(0,448,1280,272),false)
	draw_texture_rect(veil,Rect2(0,0,1280,110),false)
	halftone(Vector2(126.,629.),426.,Color(tone,.21))
	if portrait_id in ["ritsu","ema","luna","haruka"]:
		portrait(portrait_id,Rect2(-9.-slide,407.+slide*.42,306.,336.),alt)
	elif portrait_id in ["yu","man","zhou","leo","officer"]:
		portrait(portrait_id,Rect2(31.-slide,456.,247.,266.))
	elif portrait_id=="phone":
		var c=Vector2(158.,588.)
		draw_circle(c,77.,Color(BLACK,.81),true,-1.,true)
		draw_arc(c,81.,-.38,5.19,69,Color(tone,.82),2.,true)
		draw_arc(c,88.+wave(3.)*5.,1.52,4.11,34,Color(tone,.44),1.85,true)
		icon("phone",158.,577.,54.,tone)
		meterwave(113,621,91,21,tone,33)
	else:portrait(portrait_id,Rect2(55.-slide,493.,196.,199.))
	draw_texture_rect(foot,Rect2(0,657,1280,63),false)
	var w=font_width(who,25,Bold)
	var x=295.+slide
	wash(x-13.,512.,w+64.,42.,tone,-.047)
	lean_text(x+6.,544.,who,25,BLACK,.11,-.044)
	track(x+w+58.,540.,NAMES.get(who,"ARCHIVE"),16,2.,Color(IVORY,.79))
	paragraph(296.,602.,826.,line,23,IVORY,int(g.reveal),37)
	var ready=g.reveal>=line.length()
	for i in mini(g.story.size(),16):
		var dx=297.+i*16.
		var color=tone if i<=g.line else Color(GRAY,.32)
		stripe(dx,677.,11.,3.,color)
	var k=key_name("F","A")
	keycap(1160.,634.,k,IVORY,ready,16)
	if ready:arrow(1205.+wave(4.6)*3.,645.,10.,tone)
	else:icon("skip",1205.,645.,22.,GRAY)
	bind(Rect2(1116.,613.,111.,61.),"ok")
	var skip=hover=="advance_all"
	var ink=SEA if skip else IVORY
	keycap(1112.,40.,key_name("ESC","Y"),ink,skip,16)
	shadow_text(1160.,58.,"跳过",16.,ink)
	stamp("skip",1212.,52.,19.,ink)
	bind(Rect2(1092,24,152,54),"advance_all")
	if g.sequence=="chip" and g.line<3:
		var pivot=Vector2(1043,267)
		draw_circle(pivot,93.,Color(BLACK,.80),true,-1.,true)
		draw_arc(pivot,101.,-.74,3.83,55,SEA,2.,true)
		item(6,pivot.x-67.,pivot.y-67.+wave(2.)*4.,134.)
		shadow_text(pivot.x-38.,pivot.y+131.,"黑色芯片",19,IVORY,Bold)

func transit()->void:
	var a=clampf(g.fade,0.,1.)
	if a<=.001:return
	var pod=g.crossing!=null and g.crossing.chamber
	rect(0,0,1280,720,Color(Color("d5abbb") if pod else BLACK,a))


func combat()->void:
	var b=g.city.battle
	if b==null:return
	draw_texture_rect(veil,Rect2(0,0,1280,169),false)
	draw_texture_rect(foot,Rect2(0,577,1280,143),false,Color(1.,1.,1.,.81))
	var v=g.v
	var low=v.hp<30
	var hue=PINK if low else SEA
	# The same two colours mean vitality and resonance on every combat screen.
	wash(-15,31,364,64,Color(PAPER,.78),-.058)
	var dx=105.
	var life=clampf(v.hp*.01,.0,1.)
	var charge=clampf(v.sync*.01,.0,1.)
	var tint=GOLD if charge<1. else IVORY
	var live=0
	var nearest=null
	var min_gap=INF
	for e in b.foes:
		if e.dead or e.kind=="node":continue
		live+=1
		var delta_x:float=absf(e.pos.x-g.city.hero.position.x)
		if delta_x<min_gap:
			min_gap=delta_x
			nearest=e
	if low:halftone(Vector2(131.,57.),415.,Color(PINK,.18+.1*wave(7.)))
	stripe(dx-6.,53.,212.,12.,Color(GRAY,.28))
	if life>0.:stripe(dx-6.,53.,212.*life,12.,hue)
	for i in [1,2,3]:stripe(dx-6.+53.*i,53.,2.,12.,Color(PAPER,.82))
	stripe(dx-6.,71.,196.,5.,Color(GRAY,.22))
	if charge>0.:stripe(dx-6.,71.,196.*charge,5.,tint)
	medallion("ritsu",Vector2(66.,61.),36.5,hue)
	stamp("hp",128.,39.,21.,hue)
	var n=str(int(v.hp))
	lean_text(149.,46.,n,26,IVORY,.13,-.025,Latin)
	if v.ward:stamp("shield",296.,37.,22.,SEA)
	stamp("double",305.,74.,16.,tint)
	if charge>=1.:
		var at=Rect2(102.,87.,152.,36.)
		wash(103.,89.,158.,33.,VERMILION,-.034)
		keycap(113.,95.,key_name("E","RS"),IVORY,true,16)
		txt(155.,112.,"全队合击",17,IVORY,Bold)
		bind(at.grow(5.),"sync")
	if g.drill.on and g.drill.kind!=3:
		training_hud()
	elif v.fight=="mantis" and nearest!=null:
		var accent=VIOLET if b.circuit.linked else PINK
		var meter_width=444.
		var left=640.-meter_width*.5
		var ratio=clampf(nearest.life/float(nearest.maximum),0.,1.)
		stamp("wing",left+14.,43.,26.,accent)
		shadow_text(left+37.,50.,"缄默螳螂",21,IVORY,Bold)
		var state="回声锁  %d"%b.circuit.count if b.circuit.linked else "过载" if b.phase else "拟态"
		var w=font_width(state,16,Bold)
		var end=left+meter_width
		shadow_text(end-w,49.,state,16,accent,Bold)
		if b.circuit.linked:stamp("lock",end-w-16.,43.,18.,accent)
		stripe(left-2.,62.,meter_width+4.,11.,Color(BLACK,.86))
		stripe(left,64.,meter_width,7.,Color(GRAY,.27))
		if ratio>0.:stripe(left,64.,meter_width*ratio,7.,accent)
		if not g.drill.single():stripe(638.,62.,3.,11.,INK)
		if g.drill.on:training_clock(1237.,54.)
	elif live>0:
		var label:String=g.objective()
		var w=font_width(label,17)
		shadow_text(1172.-w,57.,label,17,IVORY)
		stamp("blade",1195.,51.,22.,CORAL)
		shadow_text(1215.,59.,str(live),25,IVORY,Latin)
	else:
		var label:String=g.objective()
		shadow_text(1234.-font_width(label,18),57.,label,18,IVORY)
	if b.chain>=2 and b.chain_time>0.:
		var age=clampf((b.chain_time-1.60)*5.,0.,1.) if g.archive.prefs.motion else 0.
		var mult="%02d"%b.chain
		var size=56+int(age*9.)
		var w=font_width(mult,size,Bold)
		var x=49.-age*4.
		wash(x-18.,170.,w+84.,58.,Color(BLACK,.75),-.125)
		lean_text(x+3.,217.,mult,size,VERMILION,.21,-.104)
		lean_text(x,214.,mult,size,IVORY,.21,-.104)
		lean_text(x+w+8.,194.,"连击",17,CORAL,.15,-.105)
		stroke_line(x,228.,(w+36.)*clampf(b.chain_time/1.8,0.,1.),CORAL,3.,-12.)
	combat_items(v)
	if g.fx.burst_timer>0.:
		var caption:String=g.fx.burst_name.replace("    /    ","  ·  ")
		var a=clampf(g.fx.burst_timer*4.,0.,1.)
		var w=font_width(caption,22,Bold)
		var x=640.-w*.5
		wash(x-36.,108.,w+86.,45.,Color(INK,.94*a),-.054)
		stroke_line(x-21.,155.,w+63.,Color(SEA,.81*a),2.,-13.)
		lean_text(x,142.,caption,22,Color(IVORY,a),.115,-.048)

func combat_items(v:Dictionary)->void:
	var support=Design.SUPPORT[v.support]
	var ready=v.cool<=0.
	var pos=Vector2(79.,644.)
	var ink=ROLE_TINT[v.support]
	medallion(support[3],pos,35.,ink,ready,1. if ready else .71)
	if not ready:
		draw_circle(pos,33.,Color(INK,.57),true,-1.,true)
		draw_arc(pos,37.,-PI*.5,-PI*.5+TAU*clampf(1.-v.cool/support[5],.0,1.),58,ink,3.,true)
		center(pos.x,pos.y+9.,"%.1f"%v.cool,26,IVORY,Latin)
	keycap(40.,662.,key_name("Q","LB"),IVORY if ready else GRAY,ready,16)
	bind(Rect2(29.,594.,100.,105.),"support")
	if hover=="support":shadow_text(39.,582.,support[1],17.,ink,Bold)
	for i in 2:
		var index:int=v.slots[i]
		var amount:int=v.stock[index]
		var x=176.+79.*i
		var tag="slot1" if i==0 else "slot2"
		var on=hover==tag
		var color=IVORY if amount>0 else FAINT
		draw_circle(Vector2(x,646.),27.,Color(INK,.79),true,-1.,true)
		if on:draw_arc(Vector2(x,646.),29.,-1.7,3.8,52,SEA,2.,true)
		item(index,x-22.,622.,44.,Color.WHITE if amount>0 else Color("79879b"))
		keycap(x-30.,662.,[key_name("R","LT"),key_name("T","RT")][i],color,on,15)
		shadow_text(x+12.,681.,str(amount),22,color,Latin)
		if on:shadow_text(x-31.,598.,Design.ITEMS[index][1],16,IVORY)
		bind(Rect2(x-37.,609.,75.,86.),tag)
