extends "res://tests/character.gd"

const DB = preload("res://items/catalog.gd")
const Garments = preload("res://items/regalia.gd")
const Book = preload("res://art/wardrobe.res")

func run() -> void:
	var catalog: Dictionary = DB.ITEMS
	var atlas := Image.create_empty(10*64,6*64,false,Image.FORMAT_RGBA8)
	atlas.fill(Color("1d1929"))
	var names := {}
	var icons := {}
	var outfits := {}
	for h in 20:
		for cut in 3:
			var ids := []
			for slot in 10:
				var id: String = DB.Stock.prefix(h)+str(h)+"_"+Garments.CUTS[slot][cut]
				var gear = catalog.get(id)
				expect(gear!=null,id)
				if not gear:
					quit(1)
					return
				expect(gear.slot==slot and gear.bonuses.size()==2 and gear.rarity in range(6),id+" stats")
				expect(DB.region(id)==(1+h/5 if h<10 else 3+(h-10)/2),id+" region")
				names[gear.title] = true
				if video:
					var texture := Garments.texture(gear.icon)
					icons[hash(texture.get_image().get_data())] = true
				ids.append(id)
			var kit: PackedInt32Array = Book.variants(ids)
			expect(kit.count(0)==0,"all slots")
			var idle: Image = Book.compose(kit,0,2)
			outfits[hash(idle.get_data())] = true
			atlas.blend_rect(idle,Rect2i(0,0,64,64),Vector2i(h%10*64,(cut+h/10*3)*64))
			for d in 8:
				for pose in [0,18,37,44,52,65]:
					expect(Book.compose(kit,pose,d,true).get_used_rect().has_area(),"armed pose")
	expect(names.size()==600,"unique names")
	expect(outfits.size()==60,"unique full outfits")
	if video:
		expect(icons.size()==600,"unique embroidered icons")
	DirAccess.make_dir_recursive_absolute("res://captures")
	expect(atlas.save_png("res://captures/regalia.png")==OK,"preview")
	print("Regalia: ",checks," checks, ",failures," failures")
	quit(1 if failures else 0)
