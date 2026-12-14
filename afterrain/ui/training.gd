extends "res://afterrain/ui/stations.gd"

const TRIAL_SIGNS=["pulse","dash","blade","wing"]
const PATTERN_SIGNS=["double","cross","jump","dash","wing","sweep","swap","rise","fall"]
const RANKS=["故事","标准","挑战"]

func training_screen()->void:
	var d=g.drill
	var rank:int=g.archive.prefs.difficulty
	var guide=[
		key_name("守卫收盾时，按 K 反制三次。","守卫收盾时，按 Y 反制三次。"),
		key_name("守卫挥盾时，按 SHIFT 闪过三次。","守卫挥盾时，按 RB 闪过三次。"),
		"连续突破三波封锁。剩余生命、连击和反制都会加分。",
		"挑战完整的两个阶段，或单练八种招式。"]
	tex("rooftop",Rect2(-64+wave(.26)*7.,-21.,1392.,781.))
	rect(0,0,1280,720,Color("040e1bb7"))
	draw_texture_rect(veil,Rect2(0,0,1280,423),false)
	draw_texture_rect(foot,Rect2(0,120,1280,600),false)
	rain_curtain(.35)
	page_title("天台训练","trainers")
	icon("level",1037.,83.,21.,SEA)
	txt(1061.,90.,RANKS[rank],18,IVORY,Bold)
	close_link()
	var line_y=241.
	rule(188.,line_y,906.,Color(IVORY,.19),1.35)
	for i in d.TITLES.size():
		var x=195.+296.*i
		var selected=d.kind==i
		var key="trial_%d"%i
		var over=hover==key
		var c=SEA if i<3 else VIOLET
		var y=line_y-(1.-arrival(.18+.05*i))*21.
		var r=56. if not selected else 69.+(1.-brush_phase)*9.
		var at=Vector2(x,y)
		if selected:
			halftone(at,367.,Color(c,.35))
		draw_circle(at,r,VERMILION if selected else Color(PAPER,.95),true,-1.,true)
		draw_arc(at,r+5.,-.65,4.86,66,IVORY if selected else SEA if over else Color(c,.48),2.,true)
		if selected:draw_arc(at,r+9.,1.53,3.77,36,Color(CORAL,.92),1.6,true)
		icon(TRIAL_SIGNS[i],x,y,69. if selected else 50.,IVORY if selected or over else c)
		var size=28 if selected else 22
		var w=font_width(d.TITLES[i],size,Bold)
		lean_text(x-w*.5,375. if selected else 372.,d.TITLES[i],size,IVORY if selected or over else GRAY,.11,-.043)
		if selected:stroke_line(x-w*.5-9.,384.,w+37.,VERMILION,3.,-7.)
		bind(Rect2(x-122.,153.,244.,245.),key)
	var best=d.best(rank,d.kind)
	var line=guide[d.kind]
	var w=font_width(line,19)
	var base=640.-w*.5
	center(640.,445.,line,19,IVORY)
	if best:
		icon("star",base-63.,437.,20.,GOLD)
		right(base-81.,445.,"%06d"%best,23,GOLD,Latin)
	txt(76.,506.,"支援",16,GRAY)
	for i in 3:
		var x=97.+190.*i
		var chosen=i==d.member
		var key="ally_%d"%i
		var tone=ROLE_TINT[i]
		medallion(Design.SUPPORT[i][3],Vector2(x,555.),32. if chosen else 28.,tone,chosen)
		txt(x+45.,563.,Design.SUPPORT[i][0],20,tone if chosen else IVORY if key==hover else GRAY,Bold)
		if chosen:icon("ok",x+20.,579.,21.,SEA)
		bind(Rect2(x-37.,513.,164.,87.),key)
	button(Rect2(659,522,171,63),"返回","back",false,false,key_name("ESC","B"))
	button(Rect2(853,522,365,63),"选择招式" if d.kind==3 else "开始训练","ok",true,false,key_name("ENTER","A"))
	footer([["A / D","左右","选择训练"],["W / S","上下","选择支援"]],"")
	right(1204.,675.,"训练不消耗出勤物资",16,GRAY)

func training_clock(end:float,y:float)->void:
	var sec:float=g.drill.seconds
	var clock="%02d:%05.2f"%[floori(sec/60.),fposmod(sec,60.)]
	var x=end-font_width(clock,22,Latin)
	stamp("clock",x-19.,y-7.,17.,SEA)
	shadow_text(x,y,clock,22,SEA,Latin)

func training_hud()->void:
	var d=g.drill
	var status=d.TITLES[d.kind]
	var total=d.progress if d.kind<2 else d.wave+1
	var x=1083.
	stamp(TRIAL_SIGNS[d.kind],x-24.,44.,22.,SEA)
	shadow_text(x,51.,status,20,IVORY,Bold)
	shadow_text(x+99.,52.,"%d / 3"%total,23,GOLD,Latin)
	training_clock(1233.,84.)
	if d.kind==2 and d.intro>0.:
		center(640.,69.,"第 %d 波"%(d.wave+1),24,IVORY,Bold)

func training_score()->void:
	rect(0,0,1280,720,Color("060b1984"))
	draw_texture_rect(shade,Rect2(0,0,1018,720),false)
	var d=g.drill
	var s=arrival(.45)
	halftone(Vector2(254.,226.),784.,Color(SEA,.22))
	page_title(d.TITLES[d.kind],TRIAL_SIGNS[d.kind],92.,114.,46)
	txt(365.,107.,d.rehearsal.NAMES[d.rehearsal.selected] if d.kind==3 else "演练完成",20,GOLD)
	var value="%06d"%roundi(d.result_score*s)
	lean_text(88.,277.,value,109,IVORY,.16,-.064,Latin)
	stroke_line(85.,295.,419.,VERMILION,7.,-39.)
	if d.record:
		var x=113.+font_width(value,109,Latin)
		icon("star",x,206.,27.,GOLD)
		lean_text(x+21.,216.,"新纪录",22,GOLD)
	var rows=[["clock","用时","%.2f s"%d.clear_time],["pulse","反制 / 闪避","%d  /  %d"%[g.v.parries,g.v.dodges]],["resume","最高连击",str(g.v.best)],["star","个人最佳","%06d"%d.personal_best]]
	if d.single():rows[3]=["hp","剩余生命","%d   /   100"%g.v.hp]
	for i in rows.size():
		var x=102.+257.*(i%2)
		var y=367.+92.*floorf(i/2.)
		icon(rows[i][0],x,y-6.,23.,SEA)
		txt(x+25.,y,rows[i][1],17,GRAY)
		txt(x+25.,y+37.,rows[i][2],30,IVORY,Latin)
	button(Rect2(85,562,247,53),"重新挑战","pick_0",g.cursor==0)
	button(Rect2(352,562,249,53),"选择招式" if d.kind==3 else "选择训练","pick_1",g.cursor==1)
	var hint="成绩单独保存，不消耗出勤物资。" if d.ranked else "本轮更改了难度，重新挑战后恢复计分。"
	if d.single():hint="单招练习不计入完整交战纪录。"
	txt(92,669,hint,16,GRAY if d.ranked else GOLD)

func pattern_screen()->void:
	var d=g.drill
	var book=d.rehearsal
	var active:int=book.selected
	draw_texture_rect(shade,Rect2(0,0,916,720),false)
	draw_texture_rect(foot,Rect2(0,508,1280,212),false)
	slab([0.,0.,654.,0.,568.,720.,0.,720.],Color("080f1bd1"))
	halftone(Vector2(534.,164.),545.,Color(VIOLET,.14))
	page_title("缄默螳螂","wing",59.,103.,38)
	var sub=RANKS[g.archive.prefs.difficulty]+"  /  "+Design.SUPPORT[d.member][0]
	right(551.,97.,sub,17,GRAY)
	for i in book.IDS.size():
		var x=55.+174.*(i%3)
		var y=164.+98.*floori(i/3.)
		var selected=i==active
		var k="form_%d"%i
		var tone=IVORY if selected else (VIOLET if i>5 else SEA)
		if selected:wash(x,y+3.,170.,69.,VERMILION,-.045)
		icon(PATTERN_SIGNS[i],x+26.,y+37.,28.,tone)
		txt(x+50.,y+44.,book.NAMES[i],20,IVORY if selected or hover==k else GRAY,Bold if selected else Body)
		bind(Rect2(x,y,166.,78.),k)
	icon("star" if active==0 else "aim",69.,480.,21.,GOLD if active==0 else SEA)
	txt(92.,486.,"计分挑战" if active==0 else "单招练习",17,GOLD if active==0 else SEA,Bold)
	paragraph(59.,530.,489.,book.NOTES[active],18,IVORY,-1,29)
	button(Rect2(57,595,184,56),"返回","back",false,false,key_name("ESC","B"))
	button(Rect2(252,595,306,56),"开始对练","ok",true,false,key_name("ENTER","A"))
	shortcut(59.,682.,key_name("W A S D","十字键"),"选择招式",GRAY)
	stamp("eye",1107.,652.,24.,VIOLET)
	shadow_text(1130.,660.,"动作预览",18,IVORY,Bold)
