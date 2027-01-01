extends Node2D

const DB = preload("res://items/catalog.gd")
const View = preload("res://items/loot_view.gd")
# Thresholds per ten thousand equipment rolls, independent of the drop chance.
const ODDS := [5000,8000,9400,9900,9990,10000]
var run: Node
var bag
var rng := RandomNumberGenerator.new()
var tiers := [[],[],[],[],[],[]]
var woodland := [[],[],[],[],[],[]]
var frontier: Array = []
var ground: Array[Dictionary] = []
var chest := Vector2.ZERO
var opened := false
var near := false
var time := 0.0
var opened_at := 0.0
var glints: Array[Dictionary] = []
var dry := 0
var rare := false
var trophy := ""
var starting_gold := 0

func _ready() -> void:
	bag = run.field.hero.bag
	for zone in 5:
		frontier.append([[],[],[],[],[],[]])
	for gear in DB.ITEMS.values():
		if gear.id in DB.Myths.IDS:
			continue
		var region := DB.region(gear.id)
		if region>=3:
			if gear.slot>=0 and gear.id not in DB.Stock.TROPHIES:
				frontier[region-3][gear.rarity].append(gear.id)
		elif gear.slot>=0 and region!=1:
			tiers[gear.rarity].append(gear.id)
		elif gear.slot>=0 and gear.id!="hartmask":
			woodland[gear.rarity].append(gear.id)

func reset() -> void:
	ground.clear()
	glints.clear()
	chest = Vector2.ZERO
	opened = false
	near = false
	bag.unsecured.clear()
	queue_redraw()

func begin() -> void:
	reset()
	rare = false
	trophy = ""
	starting_gold = bag.gold
	time = 0

func tier(roll: int) -> int:
	for i in ODDS.size():
		if roll<ODDS[i]:
			return i
	return ODDS.size()-1

func equipment(floor_rank := 0, rolls := 1) -> String:
	var rank := floor_rank
	var extra: int = run.field.hero.bonus("luck")
	for i in rolls+run.delve.extra:
		rank = maxi(rank,tier(rng.randi_range(0,9999)))
	if rng.randi_range(0,99)<extra:
		rank = mini(rank+1,5)
	rare = rare or rank>=3
	var group: Array = woodland[rank] if run.forest else tiers[rank]
	if run.zone>=0:
		var base: int = run.zone+1
		group = frontier[run.zone][mini(5,base+int(rank>=3))]
	return group[rng.randi_range(0,group.size()-1)]

func _frontier_drop(actor: Node, point: Vector2, zone: int) -> void:
	var prefix := DB.Stock.prefix(10+2*zone)
	if actor.kind==run.K.KING:
		trophy = DB.Stock.TROPHIES[zone]
		scatter(trophy,point)
		scatter(prefix+"heart",point)
		scatter("gold",point,60+10*zone)
		return
	var chance := minf(0.25,0.055+run.field.hero.bonus("luck")*0.002)
	if actor.elite or rng.randf()<chance:
		scatter(equipment(2,2) if actor.elite else equipment(),point)
	if actor.elite or rng.randf()<0.17:
		scatter(prefix+"ore",point)
	if rng.randf()<0.36:
		scatter("gold",point,rng.randi_range(1,4+zone))
	if rng.randf()<0.065:
		scatter(["heal","blue","green"][rng.randi_range(0,2)],point)

func place_chest() -> void:
	chest = run.START
	run.field.sound.play(&"level",0.76)
	queue_redraw()

func scatter(id: String, point: Vector2, amount := 1) -> void:
	var area: Rect2 = run.bounds.grow(-13)
	var source := point
	point = (point+Vector2.from_angle(rng.randf()*TAU)*rng.randf_range(6,23)).clamp(area.position,area.end)
	ground.append({"id":id,"pos":point,"source":source,"age":0.0,"amount":amount})
	queue_redraw()

func drop(actor: Node) -> void:
	var point: Vector2 = actor.position
	if run.zone>=0:
		_frontier_drop(actor,point,run.zone)
		return
	if actor.elite or actor.kind==run.K.KING or rng.randf()<0.035:
		var deep: bool = actor.kind==run.K.KING or (run.wave>=2 and rng.randf()<0.45)
		scatter(DB.Stock.material(0 if run.forest else 1,rng.randi_range(0,10)+(11 if deep else 0)),point)
	if run.forest:
		if actor.kind==run.K.KING:
			trophy = DB.FOREST.back()
			scatter(trophy,point)
			scatter("gold",point,50)
			scatter("shard",point,3)
			return
		if actor.elite or rng.randf()<0.58:
			scatter("leather" if actor.kind in [run.K.HOUND,run.K.ARCHER] else "wood",point,2 if actor.elite else 1)
		if rng.randf()<0.68:
			scatter("gold",point,rng.randi_range(1,1+run.wave))
		if actor.elite:
			scatter(equipment(1,2),point)
		elif rng.randf()<minf(0.35,0.10+run.field.hero.bonus("luck")*0.002):
			if rng.randf()<0.6:
				scatter(equipment(),point)
			else:
				scatter(["heal","blue","green"][rng.randi_range(0,2)],point)
		return
	if actor.kind==run.K.KING:
		trophy = equipment(3 if dry>=2 and not rare else 2,4)
		scatter(trophy,point)
		scatter("gold",point,65)
		scatter("shard",point,3)
		scatter("relic",point)
		return
	var chance: float = minf(0.35,(0.075+run.field.hero.bonus("luck")*0.003)*run.difficulty)
	if actor.elite or rng.randf()<chance:
		scatter(equipment(1,2) if actor.elite else equipment(),point)
	if actor.elite:
		scatter("shard",point)
		scatter("soul",point,2)
	elif rng.randf()<0.21:
		scatter("bone",point)
	elif rng.randf()<0.22:
		scatter(["heal","blue","green"][rng.randi_range(0,2)],point)
	if rng.randf()<0.37:
		scatter("gold",point,rng.randi_range(1,4))
	if actor.kind==run.K.WARDEN or rng.randf()<0.09:
		scatter("ore",point)

func open() -> void:
	if not chest or opened or not near:
		return
	opened = true
	opened_at = time
	if not run.forest and run.zone<0:
		run.world.contracts.advance(run.world.contracts.Job.SEAL)
	near = false
	bag.settle(false)
	run.world.checkpoint.emit()
	var prize: String = DB.FOREST[mini(run.wave-1,2)] if run.forest else equipment(1,2)
	var first := ground.size()
	for id in [prize,"heal","elixir","gold"]:
		scatter(id,chest,20 if id=="gold" else 1)
	if bag.bonus("chest")>0:
		scatter("leather" if run.forest else equipment(1,2),chest)
	# Fan out at the crest of the arc without changing any landing positions.
	for i in range(first,ground.size()):
		ground[i].fan = i-first
	run.field.sound.play(&"level")
	bag.notice.emit("Материалы защищены",2)

func grab(d: Dictionary) -> void:
	var amount: int = d.amount
	if d.id=="gold" or DB.ITEMS[d.id].slot==-2:
		amount = run.delve.scaled(amount)
	bag.collect(d.id,amount)
	if d.id=="wood" and run.forest:
		run.world.contracts.advance(run.world.contracts.Job.TIMBER,d.amount)
	if d.id=="ore" and not run.forest and run.zone<0:
		run.world.contracts.advance(run.world.contracts.Job.ORE,d.amount)
	var item: Resource = DB.ITEMS[d.id]
	if item.slot>=0 and item.rarity>=2:
		run.field.sound.play(&"parry",1.3)

func gather_all() -> void:
	for d in ground:
		grab(d)
	ground.clear()
	glints.clear()
	queue_redraw()

func victory() -> void:
	gather_all()
	if run.zone>=0:
		run.world.conquer(run.zone)
	elif run.forest:
		run.world.forest_cleared = true
	else:
		dry = 0 if rare else dry+1
		run.world.cleared = true
	bag.settle(false)
	near = false
	queue_redraw()

func tick(dt: float) -> void:
	if ground.is_empty() and not chest and glints.is_empty():
		return
	time += dt
	var reduced: bool = run.field.effects.reduced
	while not glints.is_empty() and (reduced or time-glints[0].start>=View.FLASH):
		glints.pop_front()
	var hero: Vector2 = run.field.hero.position
	near = chest!=Vector2.ZERO and not opened and hero.distance_to(chest)<=48
	if near and Input.is_action_just_pressed("interact"):
		open()
	for i in range(ground.size()-1,-1,-1):
		var d := ground[i]
		d.age += dt
		if d.age<0.24:
			continue
		var distance := hero.distance_to(d.pos)
		if distance<16:
			grab(d)
			if not reduced and glints.size()<8:
				glints.append({"pos":d.pos,"tint":View.tint(d),"start":time})
			ground.remove_at(i)
		elif distance<=63+run.field.hero.bonus("radius"):
			if not d.has("flight"):
				d.flight = distance
			d.pos = d.pos.move_toward(hero,dt*300)
		else:
			d.erase("flight")
	queue_redraw()

func _draw() -> void:
	var reduced: bool = run.field.effects.reduced
	if chest:
		View.coffer(self,chest,run.forest,opened,time,time-opened_at,reduced)
		if near and not run.forest:
			var at := chest-Vector2(31,37)
			draw_string_outline(ThemeDB.fallback_font,at,run.world.get_parent().preferences.key_label("interact")+"   Сундук",0,-1,11,4,Color("14101d"))
			draw_string(ThemeDB.fallback_font,at,run.world.get_parent().preferences.key_label("interact")+"   Сундук",0,-1,11,Color("ffdf91"))
	var hero: Vector2 = run.field.hero.position
	for d in ground:
		View.pickup(self,d,hero,reduced or ground.size()>60)
	if not reduced:
		for spark in glints:
			View.collect(self,spark,hero,time)
