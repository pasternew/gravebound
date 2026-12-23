extends RefCounted

const Arms = preload("res://combat/arsenal.gd")
const Item = preload("res://items/item.gd")
# Suffix, element, two complementary combat modifiers, enamel.
const HOUSES := [
	["рощи","earth","impact",16,"range",6,"9ee86a"],
	["шипов","poison","edge",5,"cadence",5,"4cd198"],
	["бури","wind","cadence",12,"range",8,"63d6ff"],
	["грозы","lightning","crit_damage",26,"edge",6,"bda1ff"],
	["зари","light","vamp",3,"pierce",14,"ffcc55"],
	["праха","fire","pierce",9,"impact",12,"ff8757"],
	["склепа","dark","cdr",9,"crit_damage",16,"af8af2"],
	["стужи","ice","range",10,"impact",28,"80c5ff"],
	["крови","blood","vamp",4,"edge",4,"ff5466"],
	["бездны","void","pierce",19,"cdr",13,"fa85ea"],
	["кузнеца","earth","impact",27,"pierce",12,"ea9657"],
	["набатов","light","range",7,"edge",6,"f6dfa3"],
	["костницы","dark","vamp",3,"crit_damage",23,"c4ce8d"],
	["проклятия","blood","pierce",19,"edge",8,"dc4984"],
	["шквала","wind","cadence",18,"range",13,"84ccfa"],
	["мерзлоты","ice","impact",35,"cdr",18,"c1ffff"],
	["магмы","fire","pierce",24,"crit_damage",32,"ff6630"],
	["горнила","lightning","edge",10,"cadence",17,"ffbf46"],
	["затмения","void","vamp",6,"cdr",19,"d486ff"],
	["разлома","void","pierce",29,"edge",13,"8268ff"]
]
const TROPHIES := ["z0_arm_11_09","z1_arm_13_12","z2_arm_15_23","z3_arm_17_06","z4_arm_19_29"]
const RELICS := ["Молот вечевого звона","Коса покаяния","Посох белой ночи","Топор вулкана","Клинок сингулярности"]
const ORES := [
	["Крица","ore",2],["Язык колокола","shard",2],
	["Прах жреца","soul",2],["Фаланга святого","bone",6],
	["Кристалл льда","shard",2],["Сердце метели","relic",1],
	["Обсидиан","ore",4],["Руна пламени","relic",2],
	["Осколок бездны","soul",4],["Ядро пустоты","relic",3]
]

static func prefix(h: int) -> String:
	if h<10:
		return "f_" if h<5 else "g_"
	return "z%d_"%((h-10)/2)
const FIND := [
	["Мох","Жёлудь","Смола","Липа","Лоза","Чага","Пыльца","Кора","Луб","Перо","Шёлк"],
	["Мрамор","Оникс","Пепел","Глина","Соль","Прах","Воск","Уголь","Янтарь","Ладан","Сланец"]
]
const YIELDS := [["wood","wood","dust","wood","leather","shard","dust","wood","leather","dust","leather"],
	["ore","shard","dust","ore","bone","soul","bone","ore","shard","soul","bone"]]
const JEWELS := ["94bf6f","d4a453","eb823e","d6c498","408878","cc608d","feed83","a6785a","7ddffe","b888ff","ffbcca"]

static func populate(items: Dictionary) -> void:
	for h in HOUSES.size():
		var row: Array = HOUSES[h]
		for k in 30:
			var w := Item.new()
			w.id = prefix(h)+"arm_%d_%02d"%[h,k]
			w.title = Arms.TITLES[k]+" "+row[0]
			w.icon = 2000+h*30+k
			w.style = Arms.make(k).style
			w.slot = 10+mini(w.style,1)
			w.rarity = h%5+int(k%5==h%5)
			w.bonuses = {"force":1+w.rarity,row[2]:row[3],row[4]:row[5]}
			if h>=10:
				var zone := (h-10)/2
				w.rarity = mini(5,1+zone+int(k%4==h%4))
				w.bonuses.force = 2+zone*2+w.rarity
				if w.id==TROPHIES[zone]:
					w.title = RELICS[zone]
					w.rarity = mini(5,zone+2)
					w.bonuses.force += 3
					w.bonuses[["impact","vamp","cdr","edge","pierce"][zone]] = [45,6,24,14,34][zone]
			items[w.id] = w
		if h>=10:
			var ore := Item.new()
			ore.id = prefix(h)+("heart" if h%2 else "ore")
			ore.title = ORES[h-10][0]
			ore.slot = -2
			ore.icon = 3044+h-10
			ore.rarity = mini(5,1+(h-10)/2+h%2)
			items[ore.id] = ore
	for r in 2:
		for i in 22:
			var m := Item.new()
			m.id = material(r,i)
			m.title = FIND[r][i%11]+([" рощи"," чащи"] if r==0 else [" могил"," крипты"])[i/11]
			m.slot = -2
			m.icon = 3000+r*22+i
			m.rarity = i/11+int(YIELDS[r][i%11] in ["soul","shard"])
			items[m.id] = m

static func material(region: int, index: int) -> String:
	return ("f_" if region==0 else "g_")+"raw_%02d"%index

static func refine(icon_id: int) -> Array:
	if icon_id>=3044:
		return ORES[icon_id-3044].slice(1)
	var i := icon_id-3000
	return [YIELDS[i/22][i%11],1+i%22/11]

static func icon(canvas: CanvasItem, index: int, center: Vector2, width: int, tint: Color) -> void:
	var size := Vector2.ONE*width
	var top := (center-size/2).round()
	if index<3000:
		var k := (index-2000)%30
		var h := (index-2000)/30
		var enamel := Color(HOUSES[h][6])*tint
		canvas.draw_texture_rect_region(Arms.ICON_ATLAS,Rect2(top,size),Rect2(k%6*32,k/6*32,32,32),enamel.lerp(tint,0.28))
		var p := top+size*0.23
		canvas.draw_circle(p,width*0.119,Color("100c1c")*tint)
		canvas.draw_circle(p,width*0.08,enamel)
		canvas.draw_rect(Rect2(p.round()-Vector2.ONE,Vector2(2,2)),tint)
		return
	var n := index-3000
	var color := Color(JEWELS[n%11])*tint
	if n>=44:
		color = Color(HOUSES[n-34][6])*tint
	# Individual crystal facets on a twelve-column pixel grid.
	var unit := width/12.0
	for x in range(1,11):
		var bevel := absi(x-5)
		var y := 2+bevel/2 if n<22 else 1+bevel
		match n%11:
			0,3,7: y = 3+absi(x-4)/3+int(x%3==0)
			1,8: y = 1+bevel/2
			4,9: y = 1+(10-x)/2
			6,10: y = 2+absi(x-6)%3
		if n%22>=11 and x in [3,8]:
			y -= 2
		var height := 11-y-(bevel if n%11 in [1,2,8] else bevel/2)
		if height<=0:
			continue
		var p := (top+Vector2(x,y)*unit).round()
		canvas.draw_rect(Rect2(p,Vector2(ceilf(unit),height*unit)),color.darkened(0.59 if x>=6 else 0.18))
		if x in [5,8] and height>3:
			canvas.draw_rect(Rect2(p+Vector2(0,unit),Vector2(unit,unit*(height-2))),color.lightened(0.15))
		canvas.draw_rect(Rect2(p,Vector2(ceilf(unit),unit)),color.lightened(0.44))
		if (n%11+2)&(1<<((x-1)%4)) and x<6:
			canvas.draw_rect(Rect2(p+Vector2(0,unit),Vector2(unit,unit*2)),color)
