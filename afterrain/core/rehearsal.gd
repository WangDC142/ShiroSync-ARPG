extends RefCounted

# The selection screen animates the same articulated model and poses as the
# fight. There is no combat, reward or campaign tick behind this screen.
const IDS=["","cross","vault","rush","fan","sweep","rebound","scissor","pounce"]
const NAMES=["完整交战","双镰交斩","跃起重砸","贴地突进","振翅连射","低身横扫","折返冲锋","交叉回挑","收翼俯冲"]
const LABELS=["TWO PHASES","CROSS","VAULT","RUSH","FAN","SWEEP","REBOUND","SCISSOR","POUNCE"]
const NOTES=[
	"击破回声锁，打完两个阶段。按难度单独记录成绩。",
	"前镰先落，后镰从肩部绕回。两次斩击之间有短暂的停顿。",
	"后足压低，展翅跃起。落地时的震波会向两侧散开。",
	"腹部抬高，镰尖朝前。冲出后沿原方向滑行一段距离。",
	"两对翼片依次展开。三轮飞刺从高低不同的位置射出。",
	"前足撑地，外侧长镰压向地面。横扫时会掀起一道地波。",
	"第一趟冲过目标后急停。翼片翻转，沿来路再突进一次。",
	"两镰交替下切，收势前多一次反手上挑。",
	"翅膀在半空收拢。落点在起跳时确定，触地后放出双向震波。"]
var selected:=0
var clock:=0.
var prior:=""

func single()->bool:return selected>0
func move_id()->String:return IDS[selected]
func overload()->bool:return selected>=6

func open(g,d)->void:
	if not d.on:d.origin=g.v
	d.on=true
	g.reset_ui()
	g.v=d.sheet()
	g.change("patterns",selected)
	g.city.show()
	g.city.load_room(g)
	g.city.hero.hide()
	g.city.shiro.hide()
	g.city.cam.position=Vector3(10.12,3.15,17.54)
	g.city.cam.rotation.x=deg_to_rad(-5.4)
	g.city.cam.fov=27.45
	g.audio.theme("line","air")
	clock=.0
	prior=""
	preview(g,.0)

func offer(g,d,cmd:String)->void:
	if cmd=="back":
		d.open(g)
		g.snd("back")
		return
	if cmd=="ok":
		d.start(g)
		return
	var old=selected
	if cmd.begins_with("form_"):
		selected=clampi(cmd.trim_prefix("form_").to_int(),0,8)
	elif cmd in ["left","right"]:
		selected=(selected/3)*3+posmod(selected+(1 if cmd=="right" else -1),3)
	elif cmd in ["up","down"]:
		selected=posmod(selected+(3 if cmd=="down" else -3),9)
	if old!=selected:
		g.cursor=selected
		g.snd("tick")
		clock=.0
		prior=""
		preview(g,0.)

func preview(g,dt:float)->void:
	var s=g.city
	var b=s.battle
	var e=b.foes[0]
	var index=selected if selected>0 else 1+floori(clock/3.65)%8
	var id:String=IDS[index]
	if prior!=id:
		e.boss.rig.history_clear()
		prior=id
	s.sim+=dt
	s.decor.update(dt,s.hero.position,s.cam)
	b.phase=index>=6
	b.clock+=dt
	var durations:Array=e.boss.SCORE[id]
	var local=fposmod(clock,3.65) if not single() else fposmod(clock,.91+durations[0]+durations[1]+durations[2])
	var base=.32
	e.age+=dt
	e.transforming=false
	e.face=-1
	e.style=id
	e.state="approach"
	e.start=1.
	e.timer=1.
	e.pos=Vector3(13.22,0.,3.3)
	for k in 3:
		var span:float=durations[k]
		if local>=base and local<base+span:
			e.state=["tell","strike","recover"][k]
			e.start=span
			e.timer=span-(local-base)
			break
		base+=span
	# Keep the subject within the display window. The preview compresses
	# travel only. Gameplay uses the full distances and targeting in Predator.
	var u:float=e.progress()
	if e.state=="tell":
		e.pos.x+=.25*smoothstep(0.,.68,u)
	elif e.state=="strike":
		match id:
			"vault","pounce":
				var flight=clampf(u/.789,.0,1.)
				e.pos.x+=.25-.62*smoothstep(0.,1.,flight)
				e.pos.y=3.5*flight*(1.-flight)
			"rush","rebound":
				var turn=id=="rebound" and u>.438
				var p=clampf((u-.53)/.38,.0,1.) if turn else clampf(u/(.357 if id=="rebound" else .9),.0,1.)
				e.face=1 if turn else -1
				e.pos.x+=lerpf(-.71,.12,smoothstep(.0,1.,p)) if turn else lerpf(.25,-.71,smoothstep(.0,1.,p))
			_:e.pos.x+=.25-.62*smoothstep(.0,.63,u)
	elif e.state=="recover":
		if id=="rebound":e.face=1
		var start=.12 if id=="rebound" else -.71 if id=="rush" else -.37
		e.pos.x+=start*(1.-smoothstep(.0,1.,u))
	e.visual(dt)
	clock+=dt
