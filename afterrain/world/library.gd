extends RefCounted

# Sprite coordinates are authored here, never baked into the field simulation.
const Media=preload("res://afterrain/core/resources.gd")
const RESIDENT = {
	"yu":Rect2(85,21,254,612),"man":Rect2(451,10,288,625),
	"zhou":Rect2(865,13,302,619),"umbrella":Rect2(12,640,382,658),
	"commuter":Rect2(416,663,375,633),"shiro":Rect2(823,784,345,312)
}
const WATCH={
	"ema":["watchmates",Rect2(35,8,417,1000),995.,"e2",Rect2(128,9,230,230)],
	"haruka":["watchmates",Rect2(510,12,460,996),990.,"h2",Rect2(654,15,223,223)],
	"luna":["watchmates",Rect2(1063,0,430,1009),1002.,"l2",Rect2(1120,7,262,262)],
	"leo":["nightdesk",Rect2(54,3,545,1248),1239.,"leo",Rect2(193,6,248,248)],
	"officer":["nightdesk",Rect2(687,41,489,1208),1201.,"officer",Rect2(761,44,263,263)]
}
var textures: Dictionary={}
var parts: Dictionary={}

func _init() -> void:
	for id in Media.TEXTURES:
		textures[id]=load(Media.TEXTURES[id])
	for id in RESIDENT:
		slice(id,"residents",RESIDENT[id])
	for id in WATCH:
		var data=WATCH[id]
		slice(id,data[0],data[1],data[2])
		slice("face_"+data[3],data[0],data[4])
	slice("face_r2","fieldkit",Rect2(1287,7,142,142))
	slice("vendor_closed","ticketbox",Rect2(103,15,298,541),531.)
	for i in 4:
		slice("raincoat%d"%i,"commuters",Rect2([101,541,977,1416][i],0,304,428),415)
		slice("rider%d"%i,"commuters",Rect2([95,537,977,1413][i],442,308,439),419)
	slice("chest","hardware",Rect2(20,132,607,421),414)
	slice("terminal","hardware",Rect2(747,15,402,565),553)
	slice("stereo","hardware",Rect2(20,661,588,568),555)
	slice("lock","hardware",Rect2(700,623,497,619),604)
	slice("phone","hotline",Rect2(79,76,562,2023))
	slice("train","local",Rect2(0,54,2176,612))

func slice(id: String, sheet: String, rect: Rect2, sole: float=-1.) -> void:
	var tex: Texture2D=textures[sheet]
	var sz=tex.get_size()
	var box=rect.intersection(Rect2(Vector2.ZERO,sz))
	var atlas=AtlasTexture.new()
	atlas.atlas=tex
	atlas.region=box
	atlas.filter_clip=true
	parts[id]={"source":tex,"crop":Vector4(box.position.x/sz.x,box.position.y/sz.y,box.size.x/sz.x,box.size.y/sz.y),"size":box.size,"sole":box.size.y if sole<0 else sole,"atlas":atlas}

func tex(id: String) -> Texture2D:
	return parts[id].atlas if parts.has(id) else textures[id]

func cut(id: String) -> Dictionary:
	if not parts.has(id): slice(id,id,Rect2(Vector2.ZERO,textures[id].get_size()))
	return parts[id]

