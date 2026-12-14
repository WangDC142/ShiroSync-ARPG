extends RefCounted

# One ledger belongs to the chapter controller and survives all stage replacements.
const ASSISTS := {
	"ema": {"name":"绘茉", "skill":"电子干扰", "desc":"瘫痪附近所有目标，延长近战输出窗口。", "range":470, "damage":9, "stun":2.3, "cd":8.0},
	"haruka": {"name":"悠", "skill":"重炮轰击", "desc":"轰击最近目标，可直接击碎机甲护盾。", "range":530, "damage":44, "stun":1.05, "cd":7.5},
	"luna": {"name":"露娜", "skill":"星霜术式", "desc":"同时打击大范围内的敌人，适合清群。", "range":640, "damage":28, "stun":0.35, "cd":9.0}
}
const ITEMS := {
	"med": {"name":"急救针", "limit":4, "price":16, "desc":"恢复 50 生命"},
	"ward": {"name":"应急屏障", "limit":3, "price":22, "desc":"抵消下一次伤害"},
	"cell": {"name":"支援电池", "limit":2, "price":18, "desc":"缩短支援冷却 4 秒"}
}
const DROPS := {"merc":[7,1], "rat":[4,1], "guard":[18,2], "mantis":[40,3]}
const PART_LIMIT := 12
const PART_VALUE := 3
const CONTRACT_PAY := 42
const COUNTER_PAY := 3
const CACHE_PAY := 12
const HEAL := 50
const COUNTER_STUN := 1.05
const INTEL_STUN := 0.45
const EXPOSED_BLADE := 1.5
const BLADE_RECHARGE := 0.45
const CELL_SECONDS := 4.0
const MODULE_PRICE := 65
const MODULE_RECHARGE := 0.35
const HITSTOP := 0.065

var credits := 32
var stock := {"med":0, "ward":0, "cell":0}
var tuned := false
var quick := ["med", "ward"]
var assist := ""
var locked := false
var ward_active := false
var cooldown := 0.0
var sortie := 1
var parts := 0
var intel := false
var chip := false
var cache_taken := false
var kills := 0
var counters := 0
var earned := 0
var result := {}

func select_assist(id: String) -> void:
	if not locked: assist = id

func add_stock(id: String, count: int) -> int:
	var added := mini(count, int(ITEMS[id].limit) - int(stock[id]))
	stock[id] += added
	return added

func purchase(id: String) -> String:
	var item: Dictionary = ITEMS[id]
	if stock[id] >= item.limit: return "%s已达携带上限" % item.name
	if credits < item.price: return "信用点不足"
	credits -= int(item.price)
	add_stock(id, 1)
	return "已购入%s　−%d 信用点" % [item.name, item.price]

func equip_reserve(slot: int) -> void:
	quick[slot] = reserve_item()

func reserve_item() -> String:
	for id: String in ITEMS:
		if id not in quick: return id
	return ""

func tune_module() -> String:
	if tuned: return "同步模块已强化"
	if credits < MODULE_PRICE: return "信用点不足"
	credits -= MODULE_PRICE
	tuned = true
	return "同步模块已强化　·　双刀命中加快支援回充"

func reward(amount: int) -> void:
	credits += amount
	earned += amount

func enemy_reward(kind: String) -> String:
	var drop: Array = DROPS[kind]
	kills += 1
	reward(drop[0])
	var added := mini(int(drop[1]), PART_LIMIT - parts)
	parts += added
	return "回收　+%d 信用点　·　零件 +%d" % [drop[0], added]

func open_cache() -> String:
	if not intel: return "需要隔离公告上的封签编号"
	if cache_taken: return "补给箱已清空"
	cache_taken = true
	reward(CACHE_PAY)
	var added := add_stock("ward", 1)
	return "补给箱　+%d 信用点　·　屏障 +%d" % [CACHE_PAY, added]

func snapshot() -> Dictionary:
	return {"credits":credits, "stock":stock.duplicate(), "parts":parts, "ward_active":ward_active,
		"cooldown":cooldown, "kills":kills, "counters":counters, "earned":earned}

func restore(data: Dictionary) -> void:
	credits = data.credits
	stock = data.stock.duplicate()
	parts = data.parts
	ward_active = data.ward_active
	cooldown = data.cooldown
	kills = data.kills
	counters = data.counters
	earned = data.earned

func settle() -> void:
	if not result.is_empty(): return
	var payment := CONTRACT_PAY + parts * PART_VALUE
	result = {"field":earned, "parts":parts, "payment":payment, "kills":kills, "counters":counters}
	credits += payment
	parts = 0

func next_sortie() -> void:
	sortie += 1
	result.clear()
	locked = false
	assist = ""
	ward_active = false
	cooldown = 0.0
	intel = false
	chip = false
	cache_taken = false
	earned = 0
	kills = 0
	counters = 0
