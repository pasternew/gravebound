extends RefCounted

# A left and a right fitting share one texture. The first column faces the
# neck. Small indexed stamps keep the per-frame cost independent of detail.
const Lords = preload("res://run/lords.gd")
const Broods = preload("res://run/broods.gd")
const PLATES := [
	# Bell of the wastes
	["....###...", "...#whg#..", "...#g#g#..", ".###hhg##.", "#whhhhgd#.", "#ggbggdd#.", ".#bgwagd#.", ".#dbabdd#.", ".#hggbgg#.", "#whhhhggg#", ".###dg###.", "....#a#..."],
	# Ossuary reliquary
	["...#####..", "..#whhhd#.", ".#whgggdd#", ".#hgbbbgd#", "#ggb#a#bg#", ".#db#b#bd#", "..#gdddgd#", "..#hh#gg#.", "...#h#gd#.", "...#g#d#..", "...#d##..."],
	# Glacial spearhead
	[".......##.", "......#w#.", ".....#ha#.", "..##.#hab#", ".#wh#wabd#", ".#haaaabd#", "..#habbd#.", "###whbd#..", "#hhggggd#.", ".##ggdd#..", "...#a##..."],
	# Furnace vent
	["......#...", "...#.#a#..", "..#a##ab#.", "..#baaab#.", ".##ggggd##", "#hhwhhhgg#", "#gddddddg#", ".#ga#b#g#.", ".#ga#a#g#.", "..#hggg#..", "...#gd#..."],
	# Eclipse eye
	["....###...", "..##hah##.", ".#hgdbdgh#", ".#gd###dg#", "#gd#aaa#dg#", "#habw#bah#", ".#dbb#bbd#", "..#gdddg#.", "...##a##..", "....#b#...", ".....#...."],
	# Ragged pennant
	["......###.", "....##hh#.", "..##hhgd#.", "##whggd#..", "#gggdd#...", ".#dabb#...", ".#baab#...", ".#babd#...", ".#bb#bd#..", ".#bd##d#..", "#bd#..#...", "###......."],
	# Inlaid crescent
	[".....####.", "...##whg#.", "..#hhgd#..", ".#whgd#...", ".#hgd#....", ".#gdd#.#..", "#gdbb##a#.", "#ggabbd#..", ".#gwhgd##.", "..##ghhh#.", "....####.."],
	# Manacles
	["..#####...", ".#hhggg#..", "#hgdddg#..", "#gd###g#..", ".#g#ag#...", "..##b#....", "..#gha#...", ".#hg#ag#..", ".#gd#bg#..", "..#ggd#...", "...###...."],
	# Tomb wing
	[".......###", ".....##wh#", "...##hhg#.", "..#whgd##.", ".#hg##hh#.", "#ggghhd#..", "#bad##g#..", ".#bbhgd#..", "..#gd##...", "...##....."],
	# Hanging tear
	["..####....", ".#whhh##..", "#hgghggg#.", "#gdd#gd#..", ".###g##...", "...#g#....", "..#ha#....", "..#aab#...", ".#awab#...", "..#bb#....", "...##....."],
	# Thorn blossom
	["......#...", "..##.#a#..", ".#ab#ba#..", "..#abbb###", "##bbwaaaa#", "#aawhhbb#.", ".##gggbb#.", "..#abd##..", "..#bd#....", "...##....."],
	# Carved willow
	["......####", "....##ahg#", "...#ahgd#.", "..#ahgd#..", ".#hhgd###.", ".#hgd#ah#.", "#gggdag#..", "#gdbag#...", ".#ggg#....", "..#gd#....", "...#d#...."],
	# Root hook
	[".....####.", "....#whgg#", "...#hgd#g#", "...#gd###.", ".###hgd#..", "#whhgggd#.", ".#dgbaagd#", "..#gabbd#.", "...#ggd#..", "...#gd#...", "....#d#..."],
	# Vine knot
	["....##....", "...#ah###.", "..#ahgdaa#", ".#abd###b#", "#agd#..#b#", "#bgd###gd#", ".#bghhgd#.", "..#aggd#..", "..#bg##...", "...#b#....", "....##...."],
	# Cluster of spores
	["...####...", "..#whah#..", "..#habbd#.", ".##bbdd##.", "#wa###hhg#", "#abdd#ahg#", ".#dg##bbd#", "..#ghggd#.", "...#ggd#..", "...#dd#..."],
	# Stag guardian
	["...........##..", "....##....#wh#.", "...#wh#...#hd#.", "...#hg#..#hg#..", "...#hg#..#hg#.#", ".#.#hg###hg##h#", "#a#.#hhghg#hgd#", "#ba##ghhhggd##.", ".#aa##dgggd#...", "..#bb##hhgd###.", "###ddhhggghha#", "#whhhggdbbba#..", ".#gggdbawa##...", "..#dddbabdg#...", "...#hhggghh#...", "....#######...."]
]
static var cache := {}

static func texture(index: int, trim: Color, fire: Color) -> Texture2D:
	var id := Vector3i(index,trim.to_rgba32()>>8,fire.to_rgba32()>>8)
	if cache.has(id):
		return cache[id]
	var colors := {"#":Color("110d20"),"d":Color("382039"),"g":trim,
		"h":trim.lightened(0.48),"w":Color("fff1c2"),"a":fire,"b":fire.darkened(0.44)}
	var rows: Array = PLATES[index]
	var width := 0
	for line in rows:
		width = maxi(width,line.length())
	var image := Image.create_empty(width,rows.size(),false,Image.FORMAT_RGBA8)
	for y in rows.size():
		var line: String = rows[y]
		for x in line.length():
			if line[x]!=".":
				image.set_pixel(x,y,colors[line[x]])
	cache[id] = ImageTexture.create_from_image(image)
	return cache[id]

static func paint(canvas: Node2D, unit: Node) -> void:
	if unit.kind>=5 or unit.state==unit.State.OUT:
		return
	var zone: int = unit.zone
	var crest: int = maxi(0,unit.crest)
	var forest: bool = unit.forest
	var guard: bool = forest and unit.elite and unit.kind==unit.Kind.WARDEN
	var index: int = zone if zone>=0 else (10 if forest else 5)+crest%5
	var trim: Color = Lords.METAL[zone] if zone>=0 else Color("427764" if forest else "74648a")
	var accent: Color = Lords.GLOW[zone] if zone>=0 else Color(Broods.TINT[int(forest)][crest])
	if guard:
		index = 15
	if unit.elite:
		trim = Color("b07542") if unit.phase==0 else Color("d45d35")
		if zone>=0 and unit.crest>=0:
			accent = Color(Broods.TINT[0][crest])
	var plate := texture(index,trim,accent)
	var t := clampf(unit.age/maxf(0.01,unit.duration),0,1)
	var fall := t if unit.state==unit.State.FALL else (1-t if unit.state==unit.State.RISE else 0.0)
	var wind := t if unit.state==unit.State.WIND else 0.0
	var strike := sin(t*PI) if unit.state==unit.State.ATTACK else 0.0
	var flick := 0.0 if unit.field.effects.reduced else sin(unit.elapsed*5+unit.index)
	var scale: float = unit.sprite.scale.x
	var span: float = [6,6,9,7,7][unit.kind]
	var seat: float = [18,12,25,19,21][unit.kind] if not forest else [17,12,24,21,24][unit.kind]
	var dx := roundi((strike*5-wind*3)*scale)*(-1 if unit.sprite.flip_h else 1)
	var dy := roundi((-seat+wind*2-strike*3+fall*seat*0.9+flick)*scale)
	var width := plate.get_width()
	var height := plate.get_height()
	for s: int in [-1,1]:
		var x := dx+s*roundi(span*scale+wind*2+fall*4)
		var y := dy-height+3+roundi(s*flick)
		if unit.kind==unit.Kind.HOUND and s==(-1 if unit.sprite.flip_h else 1):
			continue
		canvas.draw_texture_rect(plate,Rect2(x if s>0 else x-width,y,width*s,height),false)
		if unit.elite and fall<0.3:
			var length: int = 5+unit.phase*2+roundi(flick*s)
			var root := Vector2(x+s*4,y+height-1)
			canvas.draw_rect(Rect2(root-Vector2(1,0),Vector2(3,length)),Color("20132b"))
			canvas.draw_rect(Rect2(root,Vector2(1,length-1)),trim)
			canvas.draw_rect(Rect2(root+Vector2(-1,length-2),Vector2(3,2)),accent)
			canvas.draw_rect(Rect2(root+Vector2(0,length-2),Vector2.ONE),Color("fff4c6"))
