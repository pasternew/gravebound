extends RefCounted

const SLOTS := ["Голова","Рубаха","Плащ","Доспех","Штаны","Обувь","Перчатки","Маска","Рюкзак","Украшение","Меч","Лук / посох"]
const RANKS := ["Обычная","Необычная","Редкая","Эпическая","Легендарная","Мифическая"]
const COLORS := [Color("c4bec7"),Color("65e392"),Color("62b9ff"),Color("c98bff"),Color("ffa54c"),Color("ff5667")]
const LABELS := {
	"earth":"Земля, %",
	"hp":"Здоровье","mana":"Мана","energy":"Выносливость","armor":"Броня","power":"Урон, %","speed":"Скорость, %",
	"crit":"Крит. шанс, %","radius":"Радиус сбора","luck":"Удача","drain":"HP за убийство",
	"health":"Восст. здоровья","focus":"Восст. маны","vigor":"Восст. сил",
	"force":"Урон оружия","edge":"Крит. оружия, %","range":"Дальность",
	"magic":"Магия, %","physical":"Физ. урон, %","haste":"Скор. атак, %","crit_damage":"Урон крита, %",
	"leech":"Вампиризм, %","summon":"Призыв, %","cost":"Экономия, %","cdr":"Откат, %",
	"vamp":"Вампиризм, %","pierce":"Пробитие, %","impact":"Отдача, %","cadence":"Ритм, %",
	"regen":"HP в секунду","retaliate":"Ответный урон","dodge":"Уклонение, %","experience":"Опыт сфер, %",
	"barrier":"Щит за волну","duration":"Длит. чар, %","ability":"Урон умений, %",
	"execution":"Враг <35% HP, %","berserk":"Свои HP <40%, %",
	"ranged":"Дальний бой, %","melee":"Ближний бой, %","ice":"Лёд, %","wind":"Ветер, %",
	"lightning":"Молния, %","poison":"Яд, %","dark":"Тьма, %","blood":"Кровь, %",
	"miasma":"Яд вокруг героя","storm":"Разряд при крите","chill":"Аура холода"
}
const FOREST := ["ashblade","briarbow","oakstaff","hartmask"]
const FOREST_WEAR := ["mitts","cloak","gloves","quiver","vest"]
const Stock = preload("res://items/region_stock.gd")
const Regalia = preload("res://items/regalia.gd")
const BASE := {
	"hood":preload("res://items/data/hood.tres"),
	"linen":preload("res://items/data/linen.tres"),
	"cloak":preload("res://items/data/cloak.tres"),
	"mail":preload("res://items/data/mail.tres"),
	"pants":preload("res://items/data/pants.tres"),
	"boots":preload("res://items/data/boots.tres"),
	"gloves":preload("res://items/data/gloves.tres"),
	"mask":preload("res://items/data/mask.tres"),
	"pack":preload("res://items/data/pack.tres"),
	"ring":preload("res://items/data/ring.tres"),
	"sabre":preload("res://items/data/sabre.tres"),
	"longbow":preload("res://items/data/longbow.tres"),
	"wand":preload("res://items/data/wand.tres"),
	"helm":preload("res://items/data/helm.tres"),
	"amulet":preload("res://items/data/amulet.tres"),
	"crown":preload("res://items/data/crown.tres"),
	"mantle":preload("res://items/data/mantle.tres"),
	"tunic":preload("res://items/data/tunic.tres"),
	"shoes":preload("res://items/data/shoes.tres"),
	"blade":preload("res://items/data/blade.tres"),
	"heal":preload("res://items/data/heal.tres"),
	"blue":preload("res://items/data/blue.tres"),
	"green":preload("res://items/data/green.tres"),
	"elixir":preload("res://items/data/elixir.tres"),
	"bone":preload("res://items/data/bone.tres"),
	"shard":preload("res://items/data/shard.tres"),
	"dust":preload("res://items/data/dust.tres"),
	"gold":preload("res://items/data/gold.tres"),
	"ore":preload("res://items/data/ore.tres"),
	"soul":preload("res://items/data/soul.tres"),
	"relic":preload("res://items/data/relic.tres"),
	"vest":preload("res://items/data/vest.tres"),
	"frost":preload("res://items/data/frost.tres"),
	"hide":preload("res://items/data/hide.tres"),
	"ribs":preload("res://items/data/ribs.tres"),
	"kilt":preload("res://items/data/kilt.tres"),
	"greaves":preload("res://items/data/greaves.tres"),
	"wisp":preload("res://items/data/wisp.tres"),
	"mitts":preload("res://items/data/mitts.tres"),
	"thunder":preload("res://items/data/thunder.tres"),
	"plague":preload("res://items/data/plague.tres"),
	"veil":preload("res://items/data/veil.tres"),
	"quiver":preload("res://items/data/quiver.tres"),
	"lantern":preload("res://items/data/lantern.tres"),
	"scarf":preload("res://items/data/scarf.tres"),
	"wood":preload("res://items/data/wood.tres"),
	"leather":preload("res://items/data/leather.tres"),
	"ashblade":preload("res://items/data/ashblade.tres"),
	"briarbow":preload("res://items/data/briarbow.tres"),
	"oakstaff":preload("res://items/data/oakstaff.tres"),
	"hartmask":preload("res://items/data/hartmask.tres"),
}
const ATLAS := preload("res://art/relics.png")
static var ITEMS := BASE.duplicate()
const Myths = preload("res://items/myths.gd")

static func _static_init() -> void:
	Stock.populate(ITEMS)
	Regalia.populate(ITEMS)
	Myths.populate(ITEMS)

const REGIONS := ["Все","Лес","Погост","Деревня","Склепы","Льды","Крепость","Бездна"]
const ORIGINS := ["","Забытый лес","Погост","Мёртвая деревня","Древние катакомбы","Ледяные земли","Пепельная крепость","Бездна"]
const GEMS := [Color.WHITE,Color("65e3b1"),Color("cca2ff"),Color("ffb763"),Color("d4de91"),Color("7adfff"),Color("ff7141"),Color("fa77ec")]

static func region(id: String) -> int:
	if id in Myths.IDS:
		return 0
	if id.begins_with("z"):
		return 3+int(id.substr(1,1))
	if id.begins_with("f_"):
		return 1
	if id.begins_with("g_"):
		return 2
	if id in ["hood","linen","pants","pack","shoes","blade"]:
		return 0
	if id in FOREST or id in FOREST_WEAR or id in ["wood","leather"]:
		return 1
	if id and (ITEMS[id].slot>=0 or id in ["bone","ore","soul","relic"]):
		return 2
	return 0

static func icon(canvas: CanvasItem, index: int, center: Vector2, width := 32, tint := Color.WHITE) -> void:
	if index in Myths.ICONS:
		Myths.icon(canvas,index,center,width,tint)
		return
	if index>=2000:
		Stock.icon(canvas,index,center,width,tint)
		return
	if index>=1000:
		Regalia.icon(canvas,index,center,width,tint)
		return
	var size := Vector2.ONE*width
	canvas.draw_texture_rect_region(ATLAS,Rect2((center-size/2).round(),size),Rect2(index%8*32,index/8*32,32,32),tint)
