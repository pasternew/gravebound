extends RefCounted

const SLOTS := ["Голова","Рубаха","Плащ","Доспех","Штаны","Обувь","Перчатки","Маска","Рюкзак","Украшение","Меч","Лук / посох"]
const RANKS := ["Обычная","Необычная","Редкая","Эпическая","Легендарная","Мифическая"]
const COLORS := [Color("c4bec7"),Color("65e392"),Color("62b9ff"),Color("c98bff"),Color("ffa54c"),Color("ff5667")]
const LABELS := {
	"hp":"Здоровье","mana":"Мана","energy":"Выносливость","armor":"Броня","power":"Урон, %","speed":"Скорость, %",
	"crit":"Крит. шанс, %","radius":"Радиус сбора","luck":"Удача","drain":"HP за убийство",
	"health":"Восст. здоровья","focus":"Восст. маны","vigor":"Восст. сил",
	"force":"Урон оружия","edge":"Крит. оружия, %","range":"Дальность"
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
}
const ATLAS := preload("res://art/relics.png")

static func icon(canvas: CanvasItem, index: int, center: Vector2, width := 32, tint := Color.WHITE) -> void:
	var size := Vector2.ONE*width
	canvas.draw_texture_rect_region(ATLAS,Rect2((center-size/2).round(),size),Rect2(index%8*32,index/8*32,32,32),tint)
