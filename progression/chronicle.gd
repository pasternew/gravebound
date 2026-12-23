extends RefCounted

const DB = preload("res://items/catalog.gd")
const LEVELS := ["Обычная","Сложная","Кошмарная","Адская","Бездна"]
const HEALTH := [1.0,1.5,2.5,4.0,7.0]
const PAY := [1.0,1.3,1.8,2.5,4.0]
const RULES := ["Броня врагов","Больше элиты","Полулечение","Ускорение врагов","Стихийные руны","Второй босс"]
const MEDALS := ["Первая победа","Сто павших","Редкие находки","Мастер глубин","Наперегонки","Десятый этаж","Покоритель Бездны","Бестиарий"]
const TASKS := ["Победить босса","Убить 100 врагов","Найти 30 вещей","Пройти подземелье","Выиграть на время","Пройти 10 этажей","Победить на ×7","Изучить 25 врагов"]
const LIMITS := [1,100,30,1,1,10,1,25]
var hero: Node
var data: Dictionary

func defaults() -> Dictionary:
	return {"rank":0,"rules":0,"wins":0,"losses":0,"kills":0,"relics":{},"beasts":{},"seals":0,"depth":0,"trials":0,"vaults":0,"night":0,"medals":0,"mastery":0,"best":0}

func valid(state) -> bool:
	if not state is Dictionary:
		return false
	var blank := defaults()
	for key in state:
		if not blank.has(key):
			return false
		var value = state[key]
		if key in ["relics","beasts"]:
			if not value is Dictionary or value.size()>5000:
				return false
			for id in value:
				if not id is String or id.length()>96 or not value[id] is int or value[id]<1:
					return false
				if key=="relics" and not DB.ITEMS.has(id):
					return false
		elif not value is int or value<0 or value>{"rank":4,"rules":63,"medals":255}.get(key,2147483647):
			return false
	return true

func setup(actor: Node) -> void:
	hero = actor
	hero.career.chronicle = self
	restore({})
	hero.bag.changed.connect(scan)

func restore(state: Dictionary) -> void:
	data = defaults()
	data.merge(state.duplicate(true),true)
	scan()

func scan() -> void:
	for id in hero.bag.cells:
		discover(id)
	for id in hero.bag.reserve:
		discover(id)

func discover(id: String) -> void:
	if id and DB.ITEMS[id].slot>=0:
		data.relics[id] = 1

func values() -> Array:
	return [data.wins,data.kills,data.relics.size(),data.vaults,data.trials,data.depth,data.night,data.beasts.size()]

func claim(i: int) -> bool:
	if i not in range(MEDALS.size()) or values()[i]<LIMITS[i] or data.medals&(1<<i):
		return false
	data.medals |= 1<<i
	data.seals += 2+i
	hero.progress_changed.emit()
	return true

func buy(i: int) -> bool:
	if i not in range(DB.Myths.IDS.size()) or not hero.combat.field.safe:
		return false
	var cost := 12 if i<2 else 6
	if data.seals<cost or (i==0 and data.trials==0) or (i==1 and data.depth<5):
		return false
	data.seals -= cost
	hero.bag.collect(DB.Myths.IDS[i],1)
	hero.progress_changed.emit()
	return true

func killed(actor: Node) -> void:
	var name: String = actor.epithet
	if not name:
		name = ("Древень" if actor.forest else "Король костей") if actor.kind==5 else actor.Broods.BODY[int(actor.forest)][actor.kind]
	data.kills += 1
	data.beasts[name] = data.beasts.get(name,0)+1
	hero.progress_changed.emit()

func complete(run: Node) -> void:
	var mode: int = run.delve.mode
	data.wins += 1
	data.night += int(data.rank==4)
	if mode==1:
		data.vaults += 1
	if mode==3:
		data.trials += 1
		var seconds := maxi(1,ceili(run.elapsed))
		data.best = mini(seconds,data.best) if data.best else seconds
	data.seals += [1,4,2,5][mode]+data.rank+run.delve.extra
	hero.progress_changed.emit()
