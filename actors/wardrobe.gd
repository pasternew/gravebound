extends Resource

const Regalia = preload("res://items/regalia.gd")
var stitched := {}

# Each instruction holds a slot, its length and [sprite, position] pairs.
# Pair zero is the unequipped variant. Slots are ordered by depth per pose.
const PIECES := [
	["hood","helm","crown"],["linen","tunic","vest"],["cloak","mantle","frost"],
	["mail","hide","ribs"],["pants","kilt","greaves"],["boots","shoes","wisp"],
	["gloves","mitts","thunder"],["mask","plague","veil","hartmask"],["pack","quiver","lantern"],
	["ring","amulet","scarf"]
]
const BODY_ROWS := 88
@export var regions: Array[Rect2i] = []
@export var layers: Array[PackedInt32Array] = []
@export var weapons: Array[Vector2i] = []
@export var primary: PackedVector2Array
@export var secondary: PackedVector2Array
@export var png: PackedByteArray
var atlas: Image

func variants(ids: Array) -> PackedInt32Array:
	var result := PackedInt32Array()
	for slot in PIECES.size():
		var id: String = ids[slot]
		var cut: int = PIECES[slot].find(Regalia.base(id))+1
		result.append(cut+16*Regalia.pattern_code(id) if cut else 0)
	return result

func compose(kit: PackedInt32Array, row: int, d: int, armed := false) -> Image:
	if not atlas:
		atlas = Image.new()
		var err := atlas.load_png_from_buffer(png)
		assert(err==OK)
	var index := row*8+d
	var size := 96 if armed else 64
	var offset := Vector2i(16,16) if armed else Vector2i.ZERO
	var img := Image.create_empty(size,size,false,Image.FORMAT_RGBA8)
	var behind := d in [5,6,7]
	if armed:
		if behind:
			_add(img,weapons[index].x,weapons[index].y,Vector2i.ZERO)
		index = (38+(row if row<50 else 36+(row-50)%8))*8+d
	var parts := layers[index]
	var i := 0
	while i<parts.size():
		var slot := parts[i]
		var variant := kit[slot] if slot>=0 else 0
		var place := i+2+2*(variant%16)
		_add(img,parts[place],parts[place+1],offset,variant/16)
		i += parts[i+1]
	if armed and not behind:
		_add(img,weapons[row*8+d].x,weapons[row*8+d].y,Vector2i.ZERO)
	return img

func _add(img: Image, sprite: int, pos: int, shift: Vector2i, code := 0) -> void:
	if sprite>=0:
		var origin := Vector2i(pos%128,pos/128)+shift
		if not code:
			img.blend_rect(atlas,regions[sprite],origin)
			return
		var key := Vector2i(sprite,code)
		if not stitched.has(key):
			if stitched.size()>=2048:
				stitched.erase(stitched.keys()[0])
			stitched[key] = Regalia.embroider(atlas.get_region(regions[sprite]),code-1)
		img.blend_rect(stitched[key],Rect2i(Vector2i.ZERO,regions[sprite].size),origin)
