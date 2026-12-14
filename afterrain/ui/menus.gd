extends "res://afterrain/ui/print.gd"

const ACTION_MARK={"continue":"resume","new":"play","training":"trainers","settings":"settings","quit":"power","play":"play","bag":"bag","log":"tape","help":"pad","home":"home","retry":"again"}
const ROLE_TINT=[Color("ffb0d7"),Color("7edfff"),Color("d2adff")]
const PROFILE={"ema":"e2","haruka":"h2","luna":"l2","ritsu":"r2","leo":"leo","officer":"officer"}

func rain_curtain(strength:=1.)->void:
	if not g.archive.prefs.motion:return
	for q in motes:
		var x=fposmod(q.x-t*(47.+q.w*78.),1348.)-34.
		var y=fposmod(q.y+t*(370.+q.z*896.),771.)-27.
		var length=7.+q.z*19.
		draw_line(Vector2(x,y),Vector2(x-length*.124,y+length),Color(.69,.89,1.,(.047+.16*q.w)*strength),.77+q.z*.53,true)

func title_screen()->void:
	var u=arrival(.39)
	var drift=wave(.237)*5.
	tex("lastcall",Rect2(-12+drift,-6,1304,734))
	rain_curtain(.71)
	draw_texture_rect(shade,Rect2(0,0,752,720),false,Color(1.,1.,1.,.74))
	draw_texture_rect(foot,Rect2(0,590,1280,130),false,Color(1.,1.,1.,.75))
	halftone(Vector2(115,211),730,Color("81ecfa16"))
	for i in 23:
		var q=motes[i]
		var k=fposmod(.114*(t if g.archive.prefs.motion else 0.)+q.z,1.)
		var p=Vector2(485.+q.x*.58+35.*sin(q.x+k*3.6),722.-k*340.-q.w*284)
		draw_circle(p,1.+sin(k*PI)*1.74,Color(CORAL,sin(k*PI)*.61),true,-1,true)
	var offset=(1.-u)*-66.
	track(103.+offset,80,"S H I R O",18,1.8,IVORY)
	track(205.+offset,80,"S Y N C",18,1.9,Color("ff6545"))
	tex("callmark",Rect2(60.+offset,72.,537.,179.))
	var entries=g.main_menu()
	var menu_y=346. if entries.size()==4 else 304.
	rail(entries,menu_y,57.,119.,true)
	if not g.archive.latest.is_empty():
		var info=g.archive.latest
		var place=Design.PLACES[info.room][0]
		var s="进度已恢复" if g.archive.damaged else "已结案" if info.flags.has("closed") else place
		icon("clock",111,593,18,CYAN)
		txt(130,599,s,16,IVORY)
		latin(149.+font_width(s,16),600,format_time(info.time),18,CYAN)
	elif g.notice_t>0:
		txt(96,604,g.notice,16,GOLD)
	shortcut(96,669,key_name("W / S","十字键"),"选择",GRAY)
	shortcut(228,669,key_name("ENTER","A"),"确认",GRAY)
	meterwave(1057,667,53,23,Color(IVORY,.84),18)
	track(1129,672,"LAST CALL",15,2.,IVORY)

func rail(entries:Array,base:float,step:float,axis:float,on_cover:=false)->void:
	var selected=0 if g.mode=="confirm" else g.cursor
	var dest=base+step*selected
	if cursor_y<0. or not g.archive.prefs.motion:cursor_y=dest
	cursor_y=lerpf(cursor_y,dest,clampf(.38+brush_phase*.82,.0,1.))
	var off=1.-arrival()
	var current=entries[selected]
	var pos_x=axis-(cursor_y-base)*.074
	var w=font_width(current[0],28,Bold)+135.
	var y=cursor_y
	var left=pos_x-34.-off*50.
	if brush_phase<.96:
		wash(left+11,y-20,w+27.,35.,Color(RED,(1.-brush_phase)*.5),-.057)
	wash(left,y-23,w+10.,48.,VERMILION,-.053)
	stroke_line(left+19.,y+32.,w*.96,IVORY,2.,-12.)
	for i in entries.size():
		var ch=entries[i]
		var on=i==selected
		var x=axis-i*.074*step-off*(19.+5.*i)
		y=base+step*i
		var ink=IVORY if on else Color("d4dbe4")
		var rising=4.*wave(5.) if on else .0
		var shift=21.+rising if on else .0
		icon(ACTION_MARK.get(ch[2],"play"),x+shift+1.,y,24. if on else 20.,ink)
		lean_text(x+27.+shift,y+(9. if on else 7.),ch[0],28 if on else (21 if on_cover else 20),ink,.1,-.034 if on else -.013,Bold if on else Body)
		if on:arrow(left+w-24.+rising,y-4.,11.,IVORY)
		bind(Rect2(x-21.,y-step*.46,297.,step*.93),"pick_%d"%i)

func pause_menu()->void:
	var s=arrival()
	rect(0,0,1280,720,Color("060d17b6"))
	slab([0,0,600,0,351,720,0,720],Color("080f1df3"))
	draw_texture_rect(shade,Rect2(0,0,814,720),false)
	var cx=882.+(1.-s)*176.
	halftone(Vector2(cx,406.),1100.,Color("ff5d484d"))
	draw_circle(Vector2(cx+25.,329.),315.,Color("ec3829"),true,-1.,true)
	draw_arc(Vector2(cx+25.,329.),328.,-.44,3.69,91,Color(IVORY,.92),2.,true)
	draw_arc(Vector2(cx+25.,329.),341.,3.41,5.37,84,Color("ff593bf5"),5.,true)
	for i in 9:stroke_line(cx-438.+i*15.,180.+i*42.,802.,Color(PAPER,.15),1.4,-158.)
	tex("turnabout",Rect2(cx-331.,1.+wave(1.21)*3.,795.,795.))
	draw_texture_rect(foot,Rect2(0,479,1280,241),false)
	lean_text(88,117,"暂停",54,IVORY,.118,-.041)
	track(221,109,"PAUSE",19,4.,CORAL)
	rail(g.pause_menu(),207.,55.,124.)
	icon("pin",104,651,23,CYAN)
	txt(125,658,Design.PLACES[g.v.room][0],18,IVORY,Bold)
	latin(145+font_width(Design.PLACES[g.v.room][0],18,Bold),658,format_time(g.v.time),19,GRAY)
	var hint="训练不影响剧情存档" if g.drill.on else "从战前检查点继续" if g.v.fight!="" else "离场时自动保存"
	right(1204,655,g.objective(),21,IVORY,Bold)
	right(1204,684,hint,15,GRAY)

func confirm_box()->void:
	var p=g.prompt
	var old=g.cursor
	if g.resume_pause=="title":title_screen()
	else:pause_menu()
	hit.clear()
	rect(0,0,1280,720,Color("050914d9"))
	wash(289,237,713,243,Color("0b111e"),-.024)
	var title={"new":"重新开始出勤？","quit":"退出游戏？","retry":"回到检查点？","home":"返回标题？"}[p]
	var copy={"new":"当前进度和物资将被覆盖。","quit":"下次可从上次记录处继续。","retry":"本段消耗和战果会重置。","home":"保留交战前的记录。" if g.v.fight!="" else "将保存当前地点和物资。"}[p]
	if g.drill.on:copy="本轮训练将结束，剧情记录不受影响。"
	var w=font_width(title,37,Bold)
	icon("power" if p=="quit" else "again",640.-w*.5-25.,294.,36.,CORAL)
	lean_text(660.-w*.5,309.,title,37,IVORY,.08,-.021)
	center(640.,358.,copy,19,GRAY)
	button(Rect2(378,404,235,53),"确定","pick_0",old==0)
	button(Rect2(649,404,239,53),"取消","pick_1",old==1)

func format_time(seconds:float)->String:
	var n=floori(seconds)
	return "%02d:%02d:%02d"%[floori(n/3600.),floori(n/60.)%60,n%60]

func portrait(id:String,r:Rect2,alt:=false,small:=false)->void:
	var files={"ema":["ema","ema_tea"],"haruka":["haruka","haruka_eager"],"luna":["astra","astra_sleepy"],"ritsu":["ritsu","ritsu_thinking"]}
	if small and PROFILE.has(id):
		tex("face_"+PROFILE[id],r)
	elif files.has(id):
		var key="portrait_"+files[id][1 if alt else 0]
		var src=Rect2(84,0,853,936)
		if id=="luna":src=Rect2(12,0,1000,1040)
		if id=="haruka":src=Rect2(69,0,905,1020)
		if id=="ema":src=Rect2(63,0,915,1002)
		draw_texture_rect_region(g.art.tex(key),r,src)
	elif id in ["man","yu","zhou","leo","officer"]:
		var unit:Texture2D=g.art.tex(id)
		var size_img=unit.get_size()
		draw_texture_rect_region(unit,r,Rect2(0,0,size_img.x,size_img.x*r.size.y/r.size.x))
	elif id=="phone":fit("phone",r)
	elif id=="shiro":fit("shiro",r)
	else:item(5,r.position.x,r.position.y,r.size.x)

func options()->void:
	on_screen_title("设置","OPTIONS")
	var p=g.archive.prefs
	var titles=["音乐","环境与音效","对话速度","战斗难度","镜头动效","操作提示","全屏"]
	var glyphs=["music","sound","talk","level","camera","eye","full","ok"]
	var values=[str(p.music*10)+"%",str(p.sfx*10)+"%",["慢速","标准","即时"][p.speed],["故事","标准","挑战"][p.difficulty],"开" if p.motion else "关","开" if p.tips else "关","开" if p.full else "关"]
	var notes=["街区和战斗的配乐音量。","雨声、脚步、战斗与提示音的音量。","对话时按确认键，可直接显示整句。","敌人生命值的变化从下一场战斗生效。","控制跟拍、震动、受伤闪光和菜单动效。","隐藏探索快捷键，保留目的地和近处互动。",key_name("按 F11 可随时切换全屏。","按左右键切换全屏与窗口。"),"设置会在下次启动时保留。"]
	if g.drill.on:notes[3]="现在改动难度，本轮成绩将不计入纪录。"
	elif p.difficulty==0:notes[3]="受到的伤害降低，敌人蓄力更久。"
	elif p.difficulty==2:notes[3]="敌人可同时进攻，造成更高伤害。"
	var pick:int=g.cursor
	for i in 7:
		var y=181.+i*60.
		var focused=pick==i
		var c=IVORY if focused else Color("b6c4cd")
		if focused:
			wash(66,y-21,259.,44.,VERMILION,-.03)
			stroke_line(288.,y+21,504.,Color(CORAL,.74),1.,-5.)
		icon(glyphs[i],105,y,22,c)
		txt(135,y+7.,titles[i],21 if focused else 19,c,Bold if focused else Body)
		if i<2:
			var amount=int(p.music if i==0 else p.sfx)
			for j in 10:stripe(344.+j*18.4,y-5.,13.,10.,SEA if j<amount else GRID)
		center(673,y+7.,values[i],20,SEA if focused else IVORY,Bold if focused else Body)
		bind(Rect2(69,y-27.,730,54),"pick_%d"%i)
		for j in 2:
			var x=580+j*185
			var id=("less_" if j==0 else "more_")+str(i)
			arrow(x,y,12,CORAL if hover==id else SEA if focused else FAINT,j*2-1)
			bind(Rect2(x-24,y-25.,48,50),id)
	var a=Vector2(1020,289)
	draw_circle(a,96.,Color("07121d"),true,-1,true)
	draw_arc(a,95.,2.3,6.95,68,Color(SEA,.37),2.,true)
	draw_arc(a,104.,1.,1.+TAU*.16,28,VERMILION,5.,true)
	icon(glyphs[pick],a.x,a.y-9.*(1.-brush_phase),83.,IVORY)
	var detail=titles[pick] if pick<7 else "保存并返回"
	center(1020,462,detail,24,IVORY,Bold)
	var note:String=notes[pick]
	var cut=clampi(int(ceil(note.length()*.5)),1,17)
	if note.length()>18:
		center(1020,505,note.left(cut),17,GRAY)
		center(1020,532,note.substr(cut),17,GRAY)
	else:center(1020,505,note,17,GRAY)
	button(Rect2(74,579,379,48),"保存并返回","pick_7",pick==7)
	footer([["W / S","上下","选择"],["A / D","左右","调整"]])

