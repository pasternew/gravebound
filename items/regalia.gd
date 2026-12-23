extends RefCounted

# Three cuts per slot. Order is independent of the order of Resource imports.
const CUTS := [
	["hood","helm","crown"],["linen","tunic","vest"],["cloak","mantle","frost"],
	["mail","hide","ribs"],["pants","kilt","greaves"],["boots","shoes","wisp"],
	["gloves","mitts","thunder"],["mask","plague","veil"],["pack","quiver","lantern"],
	["ring","amulet","scarf"]
]
const NAMES := [
	["Капюшон","Шлем","Корона"],["Рубаха","Камзол","Жилет"],["Плащ","Мантия","Меха"],
	["Кольчуга","Кираса","Рёбра"],["Штаны","Килт","Поножи"],["Сапоги","Башмаки","След"],
	["Перчатки","Варежки","Краги"],["Лик","Клюв","Повязка"],["Сумка","Колчан","Фонарь"],
	["Печать","Амулет","Шарф"]
]
# House, midtone, embroidery, affinity and magnitude.
const HOUSES := [
	["Росы","178b89","adfffa","mana",6],["Тёрна","7c9828","ffb362","poison",4],
	["Ветролова","457daf","cef9ff","ranged",3],["Вереска","bf5a96","ffceac","summon",4],
	["Дубравы","299852","ffe583","earth",5],
	["Дозора","5b709d","ffad5c","hp",5],["Пепла","ad6647","ffcf62","melee",3],
	["Склепа","8457bc","63f0fa","dark",4],["Крови","bd345b","ffa989","blood",4],
	["Полнолуния","5850b8","f6dbff","magic",3],
	["Кузни","8f4834","ffcb76","physical",3],["Звонаря","5c645e","ffd985","hp",7],
	["Некрополя","4c6951","c9efa1","dark",5],["Клятвы","662039","fa698a","blood",5],
	["Инея","3968ac","aefaff","ice",6],["Пурги","6e9eae","ffffff","wind",6],
	["Шлака","841417","ff924c","berserk",5],["Горнила","c24a1f","ffe8a8","lightning",6],
	["Затмения","331e65","ee94ff","ability",5],["Разлома","5230a5","7cfdff","magic",5],
	["Зенита","d14620","fff791","physical",4],["Ночи","2848ad","53ffd9","magic",6]
]
const TRAITS := [
	[["cost",2],["armor",1],["crit",2]],[["energy",6],["ability",3],["dodge",1]],
	[["speed",2],["duration",4],["ice",5]],[["armor",1],["retaliate",2],["berserk",5]],
	[["energy",7],["physical",3],["armor",1]],[["speed",2],["dodge",1],["cdr",2]],
	[["haste",2],["pierce",3],["lightning",5]],[["crit_damage",4],["execution",4],["crit",2]],
	[["radius",7],["haste",2],["experience",3]],[["luck",2],["barrier",6],["wind",5]]
]
const ATLAS := preload("res://art/relics.png")
const Item = preload("res://items/item.gd")
static var styles := {}
static var icons := {}
static var source: Image
static var tiles := {}

static func populate(items: Dictionary) -> void:
	# The final two palettes are reserved for individually authored mythic pieces.
	for h in HOUSES.size()-2:
		var house: Array = HOUSES[h]
		for slot in CUTS.size():
			for cut in 3:
				var pattern: String = CUTS[slot][cut]
				var gear := Item.new()
				gear.id = preload("res://items/region_stock.gd").prefix(h)+str(h)+"_"+pattern
				gear.title = NAMES[slot][cut]+" "+house[0]
				gear.slot = slot
				gear.icon = 1000+h*30+slot*3+cut
				gear.rarity = (slot+cut*2+h%5)%6
				if h>=10:
					gear.rarity = mini(5,1+(h-10)/2+int((slot+cut+h)%4==0))
				var trait_info: Array = TRAITS[slot][cut]
				if trait_info[0]==house[3]:
					trait_info = ["energy",7]
				gear.bonuses[trait_info[0]] = roundi(trait_info[1]*(1+0.4*gear.rarity))
				gear.bonuses[house[3]] = roundi(house[4]*(1+0.32*gear.rarity))
				styles[gear.id] = [pattern,h+1]
				tiles[gear.icon] = items[pattern].icon
				items[gear.id] = gear

static func base(id: String) -> String:
	return styles[id][0] if styles.has(id) else id

static func pattern_code(id: String) -> int:
	return styles[id][1] if styles.has(id) else 0

# Work on the local layer, keeping the transparent border and dark outlines intact.
static func embroider(img: Image, h: int) -> Image:
	var mid := Color(HOUSES[h][1])
	var silk := Color(HOUSES[h][2])
	for y in img.get_height():
		for x in img.get_width():
			var pixel := img.get_pixel(x,y)
			if pixel.a==0 or pixel.v<0.24:
				continue
			var light := pixel.v
			var woven := mid*light*1.35 if light<0.72 else mid.lerp(silk,(light-0.72)*3.3)
			var stitch := x+y
			match h%5:
				1: stitch = x-y
				2: stitch = x+absi(y%6-3)
				3: stitch = y+absi(x%6-3)
				4: stitch = x+2*y
			if h>=10:
				match (h-10)/2:
					0: stitch = x/2+y/2
					1: stitch = absi(x%8-4)+absi(y%8-4)
					2: stitch = x-y if x%4<2 else x+y
					3: stitch = x/2+2*y
					4: stitch = x*y+x-y
					5: stitch = absi(x%6-3)*2+absi(y%6-3)
			if posmod(stitch,7)==0 and light>0.45:
				woven = silk*light
			woven.a = pixel.a
			img.set_pixel(x,y,woven)
	return img

static func texture(index: int) -> Texture2D:
	if not icons.has(index):
		if not source:
			source = ATLAS.get_image()
			if source.is_compressed():
				source.decompress()
		var tile: int = tiles[index]
		var image := source.get_region(Rect2i(tile%8*32,tile/8*32,32,32))
		icons[index] = ImageTexture.create_from_image(embroider(image,(index-1000)/30))
	return icons[index]

static func icon(canvas: CanvasItem,index: int,center: Vector2,width: int,tint: Color) -> void:
	var size := Vector2.ONE*width
	canvas.draw_texture_rect(texture(index),Rect2((center-size/2).round(),size),false,tint)
