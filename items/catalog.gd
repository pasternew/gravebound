extends RefCounted

const SLOTS := ["Голова","Рубаха","Плащ","Доспех","Штаны","Обувь","Перчатки","Маска","Рюкзак","Украшение","Меч","Лук / посох"]
const RANKS := ["Обычная","Необычная","Редкая","Эпическая","Легендарная","Мифическая"]
const COLORS := [Color("c4bec7"),Color("65e392"),Color("62b9ff"),Color("c98bff"),Color("ffa54c"),Color("ff5667")]
const LABELS := {
	"hp":"Здоровье","mana":"Мана","energy":"Выносливость","armor":"Броня","power":"Урон, %","speed":"Скорость, %",
	"crit":"Крит. шанс, %","radius":"Радиус сбора","luck":"Удача","drain":"HP за убийство",
	"health":"Восст. здоровья","focus":"Восст. маны","vigor":"Восст. сил",
	"force":"Урон оружия","edge":"Крит. оружия, %","range":"Дальность",
	"magic":"Магия, %","physical":"Физ. урон, %","haste":"Скор. атак, %","crit_damage":"Урон крита, %",
	"leech":"Вампиризм, %","summon":"Призыв, %","cost":"Экономия, %","cdr":"Откат, %",
	"vamp":"Вампиризм, %","pierce":"Пробитие, %","impact":"Отдача, %","cadence":"Ритм, %",
	"regen":"HP в секунду","retaliate":"Ответный урон","dodge":"Уклонение, %","experience":"Опыт сфер, %",
	"barrier":"Щит за волну","duration":"Длит. чар, %","ability":"Урон умений, %",
	"execution":"Враг <35% HP, %","berserk":"Свои HP <40%, %"
}
const ITEMS := {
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
}
const ATLAS := preload("res://art/relics.png")
const MATERIALS := [
	["       aa   ","     acdda  ","   aacddcba ","  acdcbcba  "," acddcbbaaa "," acbbaacdcba","abcbacddccca","abcbbccbcba "," aabbcbbba  ","   aaaaaa   "],
	["      a     ","     aba    ","   a aca a  ","  acaacaaba "," aabccdcbba "," abccddccba ","  abcdccba  ","   abccba   ","    abba    ","     aa     "],
	["     aa     "," a  adda a  ","ada addaaada","acbaaccabca "," acbdccdbca "," acddbbddca ","  abccccba  ","   adddda   ","   abbbba   ","    aaaa    "]
]
const PIGMENT := [
	["131322","404961","8fa3b3","effad8"],
	["1a1033","5342b4","3ad9d0","e4fffc"],
	["280d2a","862329","e18b38","fff293"]
]

static func icon(canvas: CanvasItem, index: int, center: Vector2, width := 32, tint := Color.WHITE) -> void:
	if index>=30:
		var rows: Array = MATERIALS[index-30]
		var step := maxi(1,roundi(width/14.0))
		for y in rows.size():
			for x in rows[y].length():
				var k := "abcd".find(rows[y][x])
				if k>=0:
					canvas.draw_rect(Rect2(center+Vector2(x-6,y-5)*step,Vector2.ONE*step),Color(PIGMENT[index-30][k])*tint)
		return
	var size := Vector2.ONE*width
	canvas.draw_texture_rect_region(ATLAS,Rect2((center-size/2).round(),size),Rect2(index%8*32,index/8*32,32,32),tint)
