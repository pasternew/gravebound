extends RefCounted

const Item = preload("res://items/item.gd")
const A = preload("res://combat/arsenal.gd")
const Cloth = preload("res://items/regalia.gd")

const IDS := [
	"dusk_edge","tide_heart",
	"solar_helm","solar_vest","solar_mantle","solar_mail","solar_boots",
	"night_hood","night_tunic","night_frost","night_ribs","night_wisp"
]
const NAMES := ["Клинок сумерек","Сердце прилива","Шлем зенита","Жилет зенита","Мантия зенита","Латы зенита","Сапоги зенита",
	"Капюшон ночи","Камзол ночи","Меха ночи","Рёбра ночи","Шаг ночи"]
const SHAPES := ["helm","vest","mantle","mail","boots","hood","tunic","frost","ribs","wisp"]
const POWERS := ["Особый • три серпа крови","Особый • стягивающая воронка"]
const ELEMENT := ["blood","void"]
const TINT := [Color("ff759e"),Color("81edff")]
const KINDS := [2,26]
const ICONS := [2602,2656]

static func populate(items: Dictionary) -> void:
	for i in IDS.size():
		var gear := Item.new()
		gear.id = IDS[i]
		gear.title = NAMES[i]
		gear.rarity = 5
		if i<2:
			gear.style = A.make(KINDS[i]).style
			gear.slot = 10+i
			gear.icon = ICONS[i]
			gear.bonuses = {"force":16,"edge":8,"crit_damage":30,"cadence":10,"vamp":5} if i==0 else {"force":18,"range":21,"cdr":15,"pierce":24,"edge":6}
		else:
			var shape: String = SHAPES[i-2]
			var house := (i-2)/5
			gear.slot = items[shape].slot
			gear.icon = 1600+house*30+(i-2)%5
			gear.bonuses = {"hp":16,"armor":2,"physical":4,"energy":6} if house==0 else {"mana":15,"magic":6,"dodge":1,"summon":5}
			gear.bonuses[["luck","radius","haste","crit","speed"][(i-2)%5]] = [4,15,4,3,7][(i-2)%5]
			Cloth.styles[gear.id] = [shape,21+house]
			Cloth.tiles[gear.icon] = items[shape].icon
		items[gear.id] = gear

static func icon(canvas: CanvasItem, index: int, center: Vector2, width: int, tint: Color) -> void:
	var i := ICONS.find(index)
	var k: int = KINDS[i]
	var size := Vector2.ONE*width
	var color: Color = TINT[i]*tint
	canvas.draw_arc(center,width*0.36,0,TAU,8,Color(color,0.65*tint.a),2)
	canvas.draw_texture_rect_region(A.ICON_ATLAS,Rect2((center-size/2).round(),size),Rect2(k%6*32,k/6*32,32,32),color)
	for s in [-1,1]:
		var p := center+Vector2(s,s)*width*0.27
		canvas.draw_rect(Rect2(p-Vector2(1,4),Vector2(2,8)),color)
		canvas.draw_rect(Rect2(p-Vector2(3,1),Vector2(6,2)),tint)
