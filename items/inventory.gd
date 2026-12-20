extends RefCounted

const DB = preload("res://items/catalog.gd")
const BAG := 30
const QUICK := BAG+12
const END := QUICK+4
signal changed
signal notice(message: String, rank: int)
var cells: Array[String] = []
var counts := {}
var reserve: Array[String] = []
var gold := 0
var bonuses := {}
var hero: CharacterBody2D
var lock := 0.0
var unsecured := {}

func setup(actor: CharacterBody2D) -> void:
	hero = actor
	cells.resize(END)
	for id in ["hood","linen","pants","shoes","pack","blade","blue","heal","green","elixir"]:
		add(id,2 if DB.ITEMS[id].slot==-1 else 1)
	for i in 4:
		cells[QUICK+i] = ["heal","blue","green","elixir"][i]
	changed.emit()

func bonus(key: String) -> int:
	return bonuses.get(key,0)

func total(id: String) -> int:
	if id=="gold":
		return gold
	if counts.has(id):
		return counts[id]
	return cells.slice(0,QUICK).count(id)+reserve.count(id)

func empty() -> int:
	for i in BAG:
		if not cells[i]:
			return i
	return -1

func add(id: String, count := 1, earned := false) -> bool:
	if not DB.ITEMS.has(id) or count<=0:
		return false
	var item: Resource = DB.ITEMS[id]
	if item.slot==-3:
		gold += count
	elif item.slot<0:
		if not counts.has(id):
			var index := empty()
			if index<0:
				return false
			cells[index] = id
		counts[id] = counts.get(id,0)+count
		if earned and item.slot==-2:
			unsecured[id] = unsecured.get(id,0)+count
	else:
		if count!=1 or empty()<0:
			return false
		cells[empty()] = id
	changed.emit()
	return true

func collect(id: String, amount: int) -> void:
	var item: Resource = DB.ITEMS[id]
	if not add(id,amount,true):
		if item.slot==-2:
			unsecured[id] = unsecured.get(id,0)+amount
		for i in amount:
			reserve.append(id)
		notice.emit("В запасе • "+item.title,item.rarity)
		changed.emit()
		return
	notice.emit("+%d  %s"%[amount,item.title],item.rarity)

func retrieve() -> void:
	for i in range(reserve.size()-1,-1,-1):
		if add(reserve[i]):
			reserve.remove_at(i)
	changed.emit()

func settle(lost: bool) -> void:
	if lost:
		for id in unsecured:
			var removed := ceili(unsecured[id]*0.5)
			var pending := mini(removed,reserve.count(id))
			for i in pending:
				reserve.erase(id)
			if removed>pending:
				_remove(id,removed-pending)
			notice.emit("Потеряно %d • %s"%[removed,DB.ITEMS[id].title],0)
	unsecured.clear()
	changed.emit()

func _remove(id: String, amount: int) -> void:
	counts[id] -= amount
	if counts[id]<=0:
		counts.erase(id)
		cells[cells.find(id)] = ""

func accepts(id: String, dest: int) -> bool:
	return id=="" or dest<BAG or DB.ITEMS[id].slot==dest-BAG

func move(src: int, dest: int) -> bool:
	if mini(src,dest)<0 or maxi(src,dest)>=END or src==dest or not cells[src]:
		return false
	var id := cells[src]
	var other := cells[dest]
	if dest>=QUICK:
		if DB.ITEMS[id].slot!=-1:
			return false
		var prev := cells.find(id,QUICK)
		if prev>=0:
			cells[prev] = other
		cells[dest] = id
	elif src>=QUICK:
		if dest>=BAG:
			return false
		cells[src] = ""
	else:
		if not accepts(id,dest) or not accepts(other,src):
			return false
		if maxi(src,dest)>=BAG+10 and hero.combat.phase!=0:
			return false
		cells[dest] = id
		cells[src] = other
		if maxi(src,dest)>=BAG:
			_rebuild(maxi(src,dest)>=BAG+10)
	hero.combat.field.sound.play(&"block",1.58)
	changed.emit()
	return true

func activate(index: int) -> bool:
	if index<0 or index>=END or not cells[index]:
		return false
	if index>=QUICK:
		cells[index] = ""
		changed.emit()
		return true
	if index>=BAG:
		return move(index,empty())
	var item: Resource = DB.ITEMS[cells[index]]
	if item.slot>=0:
		return move(index,BAG+item.slot)
	if item.slot==-1:
		return use(item.id)
	return false

func salvage(index: int) -> bool:
	if index<0 or index>=BAG or not cells[index]:
		return false
	var item: Resource = DB.ITEMS[cells[index]]
	if item.slot<0:
		return false
	cells[index] = ""
	add("dust",1+item.rarity)
	hero.combat.field.sound.play(&"break",1.25)
	notice.emit("+%d  Звёздная пыль"%(item.rarity+1),1)
	return true

func use(id: String) -> bool:
	if lock>0 or not counts.has(id) or DB.ITEMS[id].slot!=-1 or not hero.enabled:
		return false
	var stats: Node = hero.vitals
	var b: Dictionary = DB.ITEMS[id].bonuses
	var old := Vector3(stats.health,stats.mana,stats.stamina)
	stats.heal(b.get("health",0))
	stats.mana = minf(stats.max_mana,stats.mana+b.get("focus",0))
	stats.stamina = minf(stats.max_stamina,stats.stamina+b.get("vigor",0))
	if old==Vector3(stats.health,stats.mana,stats.stamina):
		return false
	stats.changed.emit()
	_remove(id,1)
	lock = 1.8
	hero.combat.field.sound.play(&"gate",1.72)
	hero.combat.field.effects.wave(hero.position,30,Color("65e3b1"))
	changed.emit()
	return true

func _rebuild(update_weapon: bool) -> void:
	bonuses.clear()
	for i in range(BAG,BAG+10):
		if cells[i]:
			var values: Dictionary = DB.ITEMS[cells[i]].bonuses
			for key in values:
				bonuses[key] = bonus(key)+values[key]
	var v: Node = hero.vitals
	v.max_health = 100+5*(hero.level-1)+bonus("hp")
	v.max_mana = 100+bonus("mana")
	v.max_stamina = 100+bonus("energy")
	v.health = v.max_health if hero.combat.field.safe else minf(v.health,v.max_health)
	v.mana = minf(v.mana,v.max_mana)
	v.stamina = minf(v.stamina,v.max_stamina)
	hero.hurtbox.armor = bonus("armor")
	v.changed.emit()
	if not update_weapon:
		return
	var f: Node = hero.combat
	f.loadout = f.KIT.duplicate()
	for i in [BAG+10,BAG+11]:
		if not cells[i]:
			continue
		var gear: Resource = DB.ITEMS[cells[i]]
		var weapon: Resource = f.KIT[gear.style].duplicate()
		weapon.id = gear.id
		weapon.title = gear.title
		weapon.rarity = gear.rarity
		weapon.damage += gear.bonuses.get("force",0)
		weapon.critical += gear.bonuses.get("edge",0)*0.01
		weapon.reach += gear.bonuses.get("range",0)
		f.loadout[gear.style] = weapon
		if gear.style!=0:
			f.secondary = gear.style
	f.weapon = f.loadout[f.weapon.style if f.weapon.style==0 else f.secondary]
