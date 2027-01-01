extends RefCounted

const DB = preload("res://items/catalog.gd")
const Forge = preload("res://items/tempering.gd")
const Arsenal = preload("res://combat/arsenal.gd")
const BAG := 30
const QUICK := BAG+12
const END := QUICK+4
signal changed
signal notice(message: String, rank: int)
var cells: Array[String] = []
var counts := {}
var copies := {}
var reserve: Array[String] = []
var gold := 0
var bonuses := {}
var hero: CharacterBody2D
var lock := 0.0
var unsecured := {}
var sets := {}
var upgrades: Array[Dictionary] = []
var rng := RandomNumberGenerator.new()

func setup(actor: CharacterBody2D) -> void:
	hero = actor
	cells.resize(END)
	for slot in END+Arsenal.TITLES.size():
		upgrades.append({} if slot<END else Forge.blank())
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
	if id=="" or not DB.ITEMS.has(id):
		return 0
	var carried: int = counts.get(id,0) if DB.ITEMS[id].slot<0 else cells.slice(0,QUICK).count(id)
	return carried+reserve.count(id)+copies.get(id,[]).size()

func bag_index(id: String) -> int:
	var i := cells.find(id)
	return i if i<BAG else -1

func stack_size(index: int) -> int:
	return 1+copies.get(cells[index],[]).size() if index>=0 and index<BAG and is_gear(index) else 1

func cycle_copy(index: int, step: int) -> void:
	if stack_size(index)<2:
		return
	var rest: Array = copies[cells[index]]
	if step>0:
		rest.push_back(upgrades[index])
		upgrades[index] = rest.pop_front()
	else:
		rest.push_front(upgrades[index])
		upgrades[index] = rest.pop_back()
	changed.emit()

static func quality(state: Dictionary) -> int:
	return state.rise*100000+state.plus*1000+100*(int(state.path>=0)+int(state.rune>=0)+int(state.enchant>=0))+state.roll

func best_first(id: String) -> void:
	if not copies.has(id):
		return
	var index := bag_index(id)
	var list: Array = copies[id]
	list.push_front(upgrades[index])
	list.sort_custom(func(a,b): return quality(a)>quality(b))
	upgrades[index] = list.pop_front()

# Consolidate only carried gear. Equipment and quick bindings stay independent.
func _merge(index: int) -> void:
	var id := cells[index]
	if not is_gear(index):
		return
	for i in BAG:
		if i!=index and cells[i]==id:
			if not copies.has(id):
				copies[id] = []
			copies[id].append(upgrades[index])
			upgrades[index] = {}
			cells[index] = ""
			best_first(id)
			return

func _refill(id: String) -> void:
	if not copies.has(id) or bag_index(id)>=0:
		return
	var i := empty()
	cells[i] = id
	upgrades[i] = copies[id].pop_front()
	if copies[id].is_empty():
		copies.erase(id)
	else:
		best_first(id)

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
		var existing := bag_index(id)
		if count!=1 or (existing<0 and empty()<0):
			return false
		var state := Forge.blank()
		if earned:
			Forge.roll(state,item.style>=0,rng)
		if existing>=0:
			if not copies.has(id):
				copies[id] = []
			copies[id].append(state)
			best_first(id)
		else:
			var index := empty()
			cells[index] = id
			upgrades[index] = state
	changed.emit()
	return true

func collect(id: String, amount: int) -> void:
	if not DB.ITEMS.has(id) or amount<1 or (DB.ITEMS[id].slot>=0 and amount!=1):
		return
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
		var id := reserve[i]
		reserve.remove_at(i)
		if not add(id,1,DB.ITEMS[id].slot>=0):
			reserve.insert(i,id)
	changed.emit()

func settle(lost: bool) -> void:
	if lost:
		for id in unsecured:
			var removed := ceili(unsecured[id]*0.5)
			_consume_material(id,removed)
			notice.emit("Потеряно %d • %s"%[removed,DB.ITEMS[id].title],0)
	unsecured.clear()
	changed.emit()

# The forge and death penalty both quote the entire stock, including overflow.
func _consume_material(id: String, amount: int) -> void:
	var pending := mini(amount,reserve.count(id))
	for i in pending:
		reserve.erase(id)
	if amount>pending:
		_remove(id,amount-pending)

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
		var carried := mini(src,dest)
		var outgoing := cells[carried]
		var incoming := cells[maxi(src,dest)]
		if maxi(src,dest)>=BAG and copies.has(outgoing) and incoming and bag_index(incoming)<0 and empty()<0:
			return false
		cells[dest] = id
		cells[src] = other
		var state := upgrades[src]
		upgrades[src] = upgrades[dest]
		upgrades[dest] = state
		if maxi(src,dest)>=BAG:
			_merge(carried)
			_refill(outgoing)
			var kinds: Array = equipped_kinds()
			if maxi(src,dest)>=BAG+10:
				var equipped = DB.ITEMS.get(cells[maxi(src,dest)])
				if equipped:
					kinds[equipped.style] = kind_at(maxi(src,dest))
					if equipped.style>0:
						hero.combat.secondary = equipped.style
			_rebuild(kinds if maxi(src,dest)>=BAG+10 else [])
	hero.combat.field.sound.play(&"block",1.58)
	changed.emit()
	return true

# Balanced rating for the whole outfit. One point corresponds roughly to
# one percent damage. Normalize flat resources and once-per-set effects.
const WEIGHTS := {
	"hp":0.25,"energy":0.14,"mana":0.14,"armor":3.0,"radius":0.1,"luck":0.5,
	"crit":1.2,"crit_damage":0.25,"leech":3.0,"drain":3.0,"regen":4.0,
	"magic":0.65,"physical":0.65,"speed":0.65,"barrier":0.22,"berserk":0.4,
	"chest":10.0,"army":15.0,"raise":12.0,"solar_pulse":18.0,"night_pulse":18.0
}

static func _rating(values: Dictionary) -> float:
	var score := 0.0
	for key in values:
		score += values[key]*WEIGHTS.get(key,0.5 if key in Forge.STONES else 1.0)
	return score

func _weapon_rating(w: Resource) -> float:
	var attack: float = w.damage*(1+w.critical*(w.multiplier-1))/(w.windup+w.active+w.recovery)
	if hero.career.mastery(w.kind)>=25:
		attack *= 1.1
	return attack*(1+0.25*w.penetration)+w.reach*0.03+w.vamp*2+w.rarity+w.targets

func _candidate(index: int, dest: int) -> Dictionary:
	var id := cells[index]
	var old := cells[dest]
	# Net number of backpack cells consumed after merging and refilling stacks.
	var space := 0
	if old!=id:
		space = int(old!="" and bag_index(old)<0)-int(not copies.has(id))
	var group := Forge.group_for(id) if dest<BAG+10 else ""
	var best := {"index":index,"dest":dest,"space":space,"group":group,"copy":-1,"score":-INF}
	if not id:
		best.score = 0.0
		if dest>=BAG+10:
			best.score = _weapon_rating(hero.combat.loadout[0 if dest==BAG+10 else hero.combat.secondary])
		return best
	var item: Resource = DB.ITEMS[id]
	for i in range(-1,stack_size(index)-1):
		var state: Dictionary = upgrades[index] if i<0 else copies[id][i]
		var score: float
		if item.style>=0:
			var w := Forge.imbue(Arsenal.make(kind_at(index)),item,state)
			score = _weapon_rating(w)+int(state.enchant>=0)*3
		else:
			score = _rating(Forge.bonuses(item,state,false))+item.rarity+state.rise
		if score>best.score:
			best.score = score
			best.copy = i
	return best

# Dynamic programming over set counts and free space. No interim swaps,
# stat clamps or signals while scoring possible outfits.
func _best_plan() -> Array:
	var groups := Forge.SET_EFFECTS.keys()
	var initial := [cells.slice(0,BAG).count("")]
	for group in groups:
		initial.append(0)
	var plans := {initial:{"score":0.0,"changes":[]}}
	for dest in range(BAG,QUICK):
		var options := [_candidate(dest,dest)]
		for i in BAG:
			if cells[i] and accepts(cells[i],dest):
				options.append(_candidate(i,dest))
		var next := {}
		for counts in plans:
			var plan: Dictionary = plans[counts]
			for option in options:
				var key: Array = counts.duplicate()
				key[0] -= option.space
				var value: float = plan.score+option.score
				if option.group:
					var g := groups.find(option.group)+1
					key[g] += 1
					var tier := [2,3,5].find(key[g])
					if tier>=0:
						value += _rating(Forge.SET_EFFECTS[option.group][tier])
				var changes: Array = plan.changes if option.index==dest else plan.changes+[option]
				if not next.has(key) or value>next[key].score or (value==next[key].score and changes.size()<next[key].changes.size()):
					next[key] = {"score":value,"changes":changes}
		plans = next
	var best := {"score":-INF,"changes":[]}
	for counts in plans:
		var plan: Dictionary = plans[counts]
		if counts[0]>=0 and (plan.score>best.score or (plan.score==best.score and plan.changes.size()<best.changes.size())):
			best = plan
	return best.changes

func equip_best() -> int:
	if hero.combat.phase!=0:
		return -1
	var plan := _best_plan()
	if plan.is_empty():
		return 0
	plan.sort_custom(func(a,b): return a.space<b.space)
	var kinds := equipped_kinds()
	for step in plan:
		var src: int = step.index
		var dest: int = step.dest
		var id := cells[src]
		if step.copy>=0:
			var copy: Dictionary = copies[id][step.copy]
			copies[id][step.copy] = upgrades[src]
			upgrades[src] = copy
		cells[src] = cells[dest]
		cells[dest] = id
		var old := upgrades[dest]
		upgrades[dest] = upgrades[src]
		upgrades[src] = old
		_merge(src)
		_refill(id)
		if dest>=BAG+10:
			var style: int = DB.ITEMS[id].style
			kinds[style] = kind_at(dest)
			if style>0:
				hero.combat.secondary = style
	_rebuild(kinds)
	hero.combat.field.sound.play(&"block",1.58)
	changed.emit()
	return plan[0].dest

func activate(index: int) -> bool:
	if index<0 or index>=END or not cells[index]:
		return false
	if index>=QUICK:
		cells[index] = ""
		changed.emit()
		return true
	if index>=BAG:
		var existing := bag_index(cells[index])
		if existing>=0:
			if index>=BAG+10 and hero.combat.phase!=0:
				return false
			if not copies.has(cells[index]):
				copies[cells[index]] = []
			copies[cells[index]].append(upgrades[index])
			best_first(cells[index])
			cells[index] = ""
			upgrades[index] = {}
			_rebuild(equipped_kinds() if index>=BAG+10 else [])
			changed.emit()
			return true
		return move(index,empty())
	var item: Resource = DB.ITEMS[cells[index]]
	if item.slot>=0:
		return move(index,BAG+item.slot)
	if item.slot==-1:
		return use(item.id)
	if item.icon>=3000 and hero.combat.field.safe:
		var recipe := DB.Stock.refine(item.icon)
		if counts[item.id]>1 and not counts.has(recipe[0]) and empty()<0:
			return false
		_remove(item.id,1)
		add(recipe[0],recipe[1])
		notice.emit("+%d  %s"%[recipe[1],DB.ITEMS[recipe[0]].title],item.rarity)
		return true
	return false

func salvage(index: int) -> bool:
	if index<0 or index>=BAG or not cells[index]:
		return false
	var item: Resource = DB.ITEMS[cells[index]]
	if item.slot<0:
		return false
	var dust: int = 1+rarity_at(index)
	cells[index] = ""
	upgrades[index] = {}
	_refill(item.id)
	if not add("dust",dust):
		for i in dust:
			reserve.append("dust")
		changed.emit()
	hero.combat.field.sound.play(&"break",1.25)
	notice.emit("+%d  Звёздная пыль"%dust,1)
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
	var tint := Color("65e3b1") if stats.health>old.x else (Color("75bfff") if stats.mana>old.y else Color("ffda75"))
	hero.combat.field.effects.rise(hero.position,tint,false)
	changed.emit()
	return true

func equipped_kinds() -> Array:
	return hero.combat.loadout.map(func(w): return w.kind)

func slot_for(kind: int) -> int:
	for i in [BAG+10,BAG+11]:
		if cells[i] and kind_at(i)==kind:
			return i
	return END+kind

func is_gear(index: int) -> bool:
	if index>=END:
		return index<upgrades.size()
	return index>=0 and index<QUICK and cells[index]!="" and DB.ITEMS[cells[index]].slot>=0

func kind_at(index: int) -> int:
	if index>=END:
		return index-END
	if not is_gear(index) or DB.ITEMS[cells[index]].style<0:
		return -1
	var item: Resource = DB.ITEMS[cells[index]]
	return (item.icon-2000)%30 if item.icon>=2000 else Forge.KINDS[item.style]

func rarity_at(index: int) -> int:
	if index>=END:
		return upgrades[index].rise
	return DB.ITEMS[cells[index]].rarity+upgrades[index].get("rise",0)

func bonuses_at(index: int) -> Dictionary:
	return Forge.bonuses(DB.ITEMS[cells[index]] if index<END else null,upgrades[index],kind_at(index)>=0)

func weapon_at(index: int) -> Resource:
	var base := Arsenal.make(kind_at(index))
	return Forge.imbue(base,DB.ITEMS[cells[index]] if index<END else null,upgrades[index])

func make_class(kind: int) -> Resource:
	if kind<0 or kind>=Arsenal.TITLES.size():
		return null
	return weapon_at(slot_for(kind))

func _rebuild(kinds: Array) -> void:
	bonuses.clear()
	sets.clear()
	for i in range(BAG,BAG+10):
		if cells[i]:
			Forge.merge(bonuses,bonuses_at(i))
			var name := Forge.group_for(cells[i])
			if name:
				sets[name] = sets.get(name,0)+1
	Forge.apply_sets(bonuses,sets)
	if kinds:
		var f: Node = hero.combat
		for i in kinds.size():
			f.loadout[i] = make_class(kinds[i])
		f.weapon = f.loadout[0 if f.weapon.style==0 else f.secondary]
	hero.recalculate()

func cost(index: int, op: int) -> Dictionary:
	if not is_gear(index) or op<0 or op>=Forge.OPS.size():
		return {}
	return Forge.price(upgrades[index],op,kind_at(index)>=0,rarity_at(index))

func blocked(index: int, op: int, choice := 0) -> String:
	if not hero.combat.field.safe:
		return "Только в убежище"
	if not is_gear(index):
		return "Выберите снаряжение"
	var kind := kind_at(index)
	var mastery: int = hero.mastery(kind) if kind>=0 else 0
	var why := Forge.reason(upgrades[index],op,choice,kind>=0,rarity_at(index),mastery)
	if why:
		return why
	var bill := cost(index,op)
	for id in bill:
		if total(id)<bill[id]:
			return "Не хватает ресурсов"
	return ""

func craft(index: int, op: int, choice := 0) -> bool:
	if blocked(index,op,choice):
		return false
	var bill := cost(index,op)
	var state := upgrades[index].duplicate()
	Forge.change(state,op,choice,kind_at(index)>=0,rng)
	for id in bill:
		if id=="gold":
			gold -= bill[id]
		else:
			_consume_material(id,bill[id])
	upgrades[index] = state
	if index>=BAG:
		_rebuild(equipped_kinds())
	hero.combat.field.sound.play(&"parry",0.9+0.07*op)
	changed.emit()
	return true

func snapshot() -> Dictionary:
	var f: Node = hero.combat
	return {"cells":cells.duplicate(),"counts":counts.duplicate(),"copies":copies.duplicate(true),"gold":gold,"reserve":reserve.duplicate(),
		"mods":upgrades.duplicate(true),"classes":equipped_kinds(),"secondary":f.secondary,"active":f.weapon.style}

static func _integer(n, minimum: int, maximum: int) -> bool:
	return typeof(n) in [TYPE_FLOAT,TYPE_INT] and n>=minimum and n<=maximum and int(n)==n

static func valid(data: Dictionary) -> bool:
	for key in ["cells","mods","reserve","classes"]:
		if not data.get(key) is Array:
			return false
	if data.cells.size()!=END or data.mods.size()!=END+Arsenal.TITLES.size() or data.classes.size()!=3:
		return false
	if not data.get("counts") is Dictionary or not _integer(data.get("gold"),0,2147483647):
		return false
	var stacks = data.get("copies",{})
	if not stacks is Dictionary:
		return false
	for id in stacks:
		var item = DB.ITEMS.get(id)
		if not item or item.slot<0 or id not in data.cells.slice(0,BAG) or not stacks[id] is Array or stacks[id].is_empty():
			return false
		for copy in stacks[id]:
			if not copy is Dictionary or not Forge.valid(copy,item.style>=0,item.rarity):
				return false
	if not _integer(data.get("secondary"),1,2) or not _integer(data.get("active"),0,2):
		return false
	if data.active!=0 and data.active!=data.secondary:
		return false
	for i in 3:
		if not _integer(data.classes[i],0,Arsenal.TITLES.size()-1) or Arsenal.make(int(data.classes[i])).style!=i:
			return false
	for id in data.reserve:
		if not DB.ITEMS.has(id) or id=="gold":
			return false
	for id in data.counts:
		if not DB.ITEMS.has(id) or DB.ITEMS[id].slot not in [-1,-2] or not _integer(data.counts[id],1,2147483647):
			return false
		if data.cells.slice(0,BAG).count(id)!=1:
			return false
	for i in data.mods.size():
		var state = data.mods[i]
		if not state is Dictionary:
			return false
		if i>=END:
			if not Forge.valid(state,true,0):
				return false
			continue
		var id = data.cells[i]
		if id=="" and state.is_empty():
			continue
		if not DB.ITEMS.has(id):
			return false
		var item = DB.ITEMS[id]
		if i>=QUICK:
			if item.slot!=-1 or not state.is_empty() or data.cells.find(id,QUICK)!=i:
				return false
		elif i>=BAG and item.slot!=i-BAG:
			return false
		elif item.slot<0:
			if not data.counts.has(id) or not state.is_empty():
				return false
		elif not Forge.valid(state,item.style>=0,item.rarity):
			return false
	return true

func restore(data: Dictionary) -> bool:
	if not valid(data):
		return false
	cells.assign(data.cells)
	reserve.assign(data.reserve)
	gold = int(data.gold)
	counts.clear()
	for id in data.counts:
		counts[id] = int(data.counts[id])
	upgrades.clear()
	for entry in data.mods:
		var state: Dictionary = entry.duplicate()
		for key in state:
			if key!="affix":
				state[key] = int(state[key])
		upgrades.append(state)
	unsecured.clear()
	copies = data.get("copies",{}).duplicate(true)
	for i in BAG:
		if is_gear(i) and cells.find(cells[i])!=i:
			_merge(i)
	var f: Node = hero.combat
	f.secondary = int(data.secondary)
	_rebuild(data.classes)
	f.weapon = f.loadout[int(data.active)]
	changed.emit()
	return true
