extends RefCounted

const DB = preload("res://items/catalog.gd")
const SHEET := preload("res://art/loot.png")
const GOLD := Color("ffda75")
const FLASH := 0.22
const FAN := [Vector2(-8,-40),Vector2(-27,-24),Vector2(13,-30),Vector2(31,-15),Vector2(-33,-5)]

static func tint(d: Dictionary) -> Color:
	return GOLD if d.id=="gold" else DB.COLORS[DB.ITEMS[d.id].rarity]

static func detail(c: CanvasItem, pos: Vector2, frame: int, color := Color.WHITE) -> void:
	c.draw_texture_rect_region(SHEET,Rect2(pos.round()-Vector2(10,10),Vector2(20,20)),Rect2(frame*40+10,90,20,20),color)

static func coffer(c: CanvasItem, point: Vector2, forest: bool, opened: bool, clock: float, age: float, reduced: bool) -> void:
	var frame := 0
	if opened:
		frame = 7 if reduced else mini(7,1+int(age*24))
	c.draw_texture_rect_region(SHEET,Rect2(point-Vector2(20,35),Vector2(40,40)),Rect2(frame*40,int(forest)*40,40,40))
	if reduced:
		return
	var color := Color("99ffbe") if forest else GOLD
	if not opened:
		var shine := fmod(clock,2.1)
		if shine<0.32:
			detail(c,point-Vector2(0,15),3+int(shine*12),color)
		elif shine>1.0 and shine<1.24:
			detail(c,point-Vector2(7,23),3+int((shine-1)*16),Color.WHITE)
	elif age>0.07 and age<0.52:
		var t := (age-0.07)/0.45
		for i in 7:
			var offset := Vector2((i*17%37-18)*(0.4+t),t*(t*43-32-i*11%30))
			detail(c,point+offset-Vector2(0,16),3+int(t*3),Color(color,1-t*t))

static func pickup(c: CanvasItem, d: Dictionary, hero: Vector2, reduced: bool) -> void:
	var item: Resource = DB.ITEMS[d.id]
	var gear: bool = item.slot>=0
	var point: Vector2 = d.pos
	var lift := 12.0 if gear else 8.0
	var shine := tint(d)
	if not reduced:
		if d.age<0.24:
			var delay := 0.065 if d.has("fan") else 0.0
			if d.age<delay:
				return
			var t: float = (d.age-delay)/(0.24-delay)
			point = d.source.lerp(point,t*t)
			if d.has("fan"):
				point += FAN[d.fan]*4*t*(1-t)
				lift += (17-lift)*(1-t)
			else:
				lift += 13*4*t*(1-t)
		elif d.has("flight"):
			var away := hero.direction_to(point)
			var t := clampf(1-point.distance_to(hero)/d.flight,0,1)
			lift += 8*sin(t*PI)
			for i in range(1,3):
				var tail := point+away*5*i-Vector2(0,lift-2*i)
				detail(c,tail,5-i,Color(shine,0.8/i))
		else:
			lift += sin(d.age*3.5+point.x)*1.3
	if reduced or d.age>=0.24:
		detail(c,point,7)
	var center := (point-Vector2(0,lift)).round()
	if gear:
		var rank: int = item.rarity
		# Crown and wing silhouettes distinguish tiers even without hue.
		DB.icon(c,item.icon,center,24)
		if reduced or (d.age>=0.24 and not d.has("flight")):
			c.draw_texture_rect_region(SHEET,Rect2(point.round()-Vector2(12,5),Vector2(24,9)),Rect2(40*rank+8,80,24,9),shine)
		if not reduced and rank>1:
			var phase := fmod(float(d.age)+item.icon*0.37,1.5)
			if phase<0.3:
				detail(c,center+Vector2(7,-7),3+int(phase*13),shine)
	elif d.id=="gold":
		detail(c,center,2 if d.amount>=10 else int(d.amount>1))
	else:
		DB.icon(c,item.icon,center,18)

static func collect(c: CanvasItem, spark: Dictionary, hero: Vector2, clock: float) -> void:
	var t: float = (clock-spark.start)/FLASH
	var side := 1 if spark.pos.x>=hero.x else -1
	var at := hero+Vector2(side*(12+sin(t*PI)*7),-8-22*t+(spark.pos.y-hero.y)*0.62)
	detail(c,at,3+int(t*4),Color(spark.tint,1-t*t))
