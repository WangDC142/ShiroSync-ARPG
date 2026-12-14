extends RefCounted

# Local pools are in metres along the walkable street. Geometry, window
# apertures, floor light and the figure share the same world coordinates.
const LAMPS={
	"home":[[.94,"ff9b56",3.6],[8.72,"7ae8fb",5.5],[11.88,"66ffcd",2.23],[16.3,"ff914f",3.17]],
	"office":[[2.7,"ffb05d",3.1],[7.91,"8ddfff",3.44],[10.78,"55ffe4",3.11],[13.84,"88d9fc",3.4],[18.51,"ff9e53",3.5]],
	"platform":[[1.42,"f6a779",3.6],[7.7,"91eaff",5.8],[13.4,"84e1ff",4.7],[16.8,"60feb2",2.66],[22.72,"ffa270",4.1]],
	"street":[[2.19,"ffd494",2.6],[7.21,"ff7144",4.3],[13.97,"4fe7dc",2.7],[17.73,"66e6ff",3.4],[22.9,"ffc05d",2.76],[27.44,"ff8074",3.32],[31.2,"4dc6ff",3.58],[38.83,"fd58da",4.47],[45.1,"64f8df",4.1]],
	"market":[[2.72,"f78e58",3.7],[6.21,"ee8c43",2.6],[10.41,"c177fc",4.7],[15.4,"ff7e60",3.86],[20.72,"f8a97b",3.26]],
	"shaft":[[3.1,"ffac7e",4.1],[7.76,"78cfe7",4.6],[14.72,"76eee4",3.93],[21.45,"f69d5c",4.41],[28.98,"91e8f7",4.7],[33.85,"a983ff",3.67]],
	"core":[[3.26,"8ffbff",3.1],[10.38,"ec82ff",7.1],[17.61,"8edfff",3.7]],
	"laundry":[[1.36,"ffb876",2.7],[5.35,"ffae5a",3.84],[12.18,"ffb05b",6.5],[17.28,"f99b61",3.67]],
	"return":[[1.05,"ffb671",5.1],[7.1,"ff9357",3.36],[13.56,"ffe297",6.3],[20.75,"ffb896",5.1]],
	"roof":[[3.5,"74c9ff",5.6],[11.21,"ed9df7",6.4],[17.4,"91e6ff",4.8]]
}
var sources=[]
var area=""
var rail:=Vector4.ZERO
var window:=Vector2.ZERO
var entrance
var entrance_level:=0.
var decks:Array=[]

func prepare(room:String)->void:
	area=room
	window={"home":Vector2(4.91,13.31),"office":Vector2(6.,15.13),"laundry":Vector2(8.8,14.56),"platform":Vector2(3.66,20.57),"roof":Vector2(1.,20.9)}.get(room,Vector2.ZERO)
	for p in LAMPS[room]:sources.append([p[0],Color(p[1]),1./p[2]])

func advance(d)->void:
	if area=="shaft" and decks.is_empty():decks=d.LEDGES
	rail=d.life.skyline.express
	entrance=null
	entrance_level=0.
	for e in d.life.entries.values():
		if e.phase>entrance_level:
			entrance=e
			entrance_level=e.phase
	shade(d.stage.hero)
	for name in d.actors:
		if name in ["man","yu","zhou","haruka","leo","ema","officer","luna","team","citizen","machine"] or name.begins_with("Passer"):
			shade(d.actors[name])
	var arena=d.stage.battle
	if arena!=null:
		for enemy in arena.foes:
			if enemy.kind!="node":shade(enemy.view)
	if window.y>.0:
		for m in d.skin:
			m.set_shader_parameter("express",rail)
			m.set_shader_parameter("aperture",window)

func shade(actor)->void:
	if not actor.visible:return
	var x:float=actor.position.x
	var pz:float=actor.position.z
	var dir=.0
	var intensity=.0
	var hue=Color(.0,.0,.0,1.)
	for lamp in sources:
		var offset:float=x-lamp[0]
		var n=maxf(.0,1.-absf(offset)*lamp[2])
		if n<=.0:continue
		var w=n*n*(3.-2.*n)
		hue+=lamp[1]*w
		intensity+=w
		dir+=w*clampf(offset*.28,-.72,.72)
	if entrance and absf(x-entrance.mouth.x)<2.14:
		var k=(1.-smoothstep(.23,2.14,absf(x-entrance.mouth.x)))*entrance_level*1.8
		hue+=entrance.illum*k
		intensity+=k
		dir+=k*(x-entrance.mouth.x)*.47
	if intensity>.03:hue/=intensity
	else:hue=Color("8fa5d2")
	var beam=0.
	if rail.z>.0 and x>=window.x and x<=window.y:
		var moving=rail.x+rail.w*pz*.18
		beam=1.-smoothstep(.05,2.31,absf(x-moving))
		hue=hue.lerp(Color("ffda96"),beam*.57)
	var strength=clampf(.078+intensity*.235+beam*.31,.07,.61)
	var ray=Vector2(dir*.85,.64+minf(.37,intensity*.39))
	if area=="laundry":
		ray=Vector2(-.91+.023*(x-11.),1.26)
		strength*=1.18
	elif area=="return":ray=Vector2(-.52,.83)
	elif area=="shaft":ray*=.34
	var shadow_level=(.199 if actor.wet else .261)+strength*.26
	if area=="laundry":shadow_level+=.135
	if area=="shaft":shadow_level*=.75
	if area=="core":strength*=1.08
	hue.a=strength
	if area=="shaft":
		actor.bounds=Vector2.ZERO
		for deck in decks:
			if absf(deck[2]-actor.ground)<.06 and x>=deck[0] and x<=deck[1]:
				actor.bounds=Vector2(deck[0]-x,deck[1]-x)
				break
	actor.illuminate(hue,ray,shadow_level)
