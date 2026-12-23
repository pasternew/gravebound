extends RefCounted

# Every craft operates on a copy. Nothing in the Resource catalog is mutable.
const DB = preload("res://items/catalog.gd")
const KINDS := [0,18,23]
const SETS := {
	"Странник":["hood","mantle","shoes","tunic","amulet","hide","greaves","thunder","plague","quiver"],
	"Берсерк":["helm","mail","boots","gloves","linen","pack","frost","kilt","veil","scarf"],
	"Некромант":["crown","cloak","mask","pants","ring","vest","ribs","wisp","mitts","lantern"]
}
const SET_EFFECTS := {
	"Зенит":[{"armor":4},{"physical":20},{"solar_pulse":1}],
	"Ночь":[{"mana":40},{"magic":20},{"night_pulse":1}],
	"Странник":[{"speed":15},{"radius":32},{"chest":1}],
	"Берсерк":[{"haste":10},{"berserk":18},{"fury":4}],
	"Некромант":[{"magic":15},{"raise":1},{"army":1}]
}
const SET_TEXT := {
	"Зенит":["Броня +4","Физ. урон +20%","Особый • огненная волна"],
	"Ночь":["Мана +40","Магия +20%","Особый • призыв и +8 маны"],
	"Странник":["Скорость +15%","Сбор +32","Ещё 1 вещь в сундуке"],
	"Берсерк":["Скорость атак +10%","Урон +18% при HP <40%","Ярость на 4 с при ранении"],
	"Некромант":["Магия +15%","Скелет за убийство","Армия при призыве"]
}
const STONES := ["fire","ice","lightning","poison","dark","light","blood","void","wind","earth"]
const ELEMENT := ["Огонь","Лёд","Молния","Яд","Тьма","Свет","Кровь","Пустота","Ветер","Земля"]
const POWERS := ["Поджигание","Заморозка","Цепной разряд","Отравление","Проклятие","Урон по нежити","Кровотечение","Ослабление брони","Отбрасывание","Оглушение"]
const WEAVE := [{"magic":5},{"armor":1},{"haste":3},{"power":3},{"summon":8},{"hp":12},{"leech":1},{"cdr":3},{"speed":4},{"energy":12}]
const RUNES := ["Игла","Отзвук","Порыв","Жатва","Молот"]
const SIGILS := [{"pierce":20},{"crit_damage":22},{"cadence":10},{"vamp":4},{"impact":40}]
const BRANCHES := ["Раскол","Вихрь","Голод"]
const EVOLUTIONS := [{"pierce":35,"impact":45},{"cadence":18,"edge":8},{"vamp":6,"crit_damage":30}]
const ARMOR_ROLL := {"speed":4,"power":3,"hp":12,"mana":14,"crit":3,"luck":4,"energy":14,"radius":20}
const WEAPON_ROLL := {"edge":5,"range":10,"pierce":15,"force":4,"cadence":6}
# A final temper awakens the item's intrinsic trait, independent of its affix.
const AWAKEN := {
	"hartmask":{"barrier":32},
	"hood":{"cost":6},"linen":{"regen":1},"cloak":{"dodge":5},"mail":{"retaliate":7},
	"pants":{"haste":6},"boots":{"execution":13},"gloves":{"crit_damage":18},
	"mask":{"leech":3},"pack":{"experience":20},"ring":{"barrier":20},
	"helm":{"berserk":18},"amulet":{"ability":12},"crown":{"summon":20},
	"mantle":{"duration":22},"tunic":{"cdr":7},"shoes":{"radius":35},
	"vest":{"summon":16},"frost":{"barrier":26},"hide":{"physical":10},
	"ribs":{"blood":25},"kilt":{"berserk":21},"greaves":{"drain":2},
	"wisp":{"magic":11},"mitts":{"ice":20},"thunder":{"haste":7},
	"plague":{"execution":16},"veil":{"pierce":13},"quiver":{"ranged":15},
	"lantern":{"experience":19},"scarf":{"speed":10}
}
const OPS := ["Закалить","Зачаровать","Перековать","Редкость","Руна","Эволюция"]
const MILESTONES := ["+5  •  Критический шанс +4%","+10  •  Откат приёма −12%","+15  •  Пробитие +15%","+20  •  Вампиризм +3%"]

static func blank() -> Dictionary:
	return {"plus":0,"rise":0,"path":-1,"rune":-1,"enchant":-1,"affix":"","roll":0,"crafts":0}

static func valid(state: Dictionary, weapon: bool, rarity: int) -> bool:
	for key in blank():
		if key=="affix":
			continue
		var n = state.get(key)
		if typeof(n) not in [TYPE_INT,TYPE_FLOAT] or n!=int(n):
			return false
	if state.size()!=blank().size() or state.plus<0 or state.plus>(20 if weapon else 10):
		return false
	if state.rise<0 or state.rise+rarity>5 or state.enchant< -1 or state.enchant>=STONES.size():
		return false
	if state.path< -1 or state.path>=BRANCHES.size() or state.rune< -1 or state.rune>=RUNES.size():
		return false
	if state.path>=0 and (not weapon or state.plus<10):
		return false
	if state.rune>=0 and (not weapon or state.plus<5):
		return false
	var minimum: int = state.plus+state.rise+int(state.rune>=0)+int(state.path>=0)+int(state.enchant>=0)
	if state.crafts<minimum or state.crafts>1000000 or not state.get("affix") is String:
		return false
	var limits: Dictionary = WEAPON_ROLL if weapon else ARMOR_ROLL
	if state.affix=="":
		return state.roll==0
	return limits.has(state.affix) and state.roll>=1 and state.roll<=limits[state.affix]

static func group_for(id: String) -> String:
	var myth := DB.Myths.IDS.find(id)
	if myth>=2:
		return "Зенит" if myth<7 else "Ночь"
	id = DB.Regalia.base(id)
	for set_id in SETS:
		if id in SETS[set_id]:
			return set_id
	return ""

static func merge(into: Dictionary, add: Dictionary) -> void:
	for key in add:
		into[key] = into.get(key,0)+add[key]

static func apply_sets(into: Dictionary, sets: Dictionary) -> void:
	for key in sets:
		for i in 3:
			if sets[key]>=[2,3,5][i]:
				merge(into,SET_EFFECTS[key][i])

static func roll(state: Dictionary, weapon: bool, rng: RandomNumberGenerator) -> void:
	var limits: Dictionary = WEAPON_ROLL if weapon else ARMOR_ROLL
	var keys := limits.keys()
	keys.erase(state.affix)
	state.affix = keys[rng.randi_range(0,keys.size()-1)]
	state.roll = rng.randi_range(1,limits[state.affix])

static func growth(level: int) -> int:
	return mini(level,10)*5+clampi(level-10,0,5)*6+maxi(0,level-15)*8

static func bonuses(gear, state: Dictionary, weapon: bool) -> Dictionary:
	var result: Dictionary = {} if gear==null else gear.bonuses.duplicate()
	if not state:
		return result
	if state.affix:
		merge(result,{state.affix:state.roll})
	if weapon:
		if state.plus>=5:
			merge(result,{"edge":4})
		if state.plus>=10:
			merge(result,{"cdr":12})
		if state.plus>=15:
			merge(result,{"pierce":15})
		if state.plus>=20:
			merge(result,{"vamp":3})
		if state.rise>0:
			merge(result,{"force":state.rise*2})
		if state.path>=0:
			merge(result,EVOLUTIONS[state.path])
		if state.rune>=0:
			merge(result,SIGILS[state.rune])
	else:
		if state.plus:
			merge(result,{"hp":state.plus*2})
			if state.plus>=5:
				merge(result,{"armor":state.plus/5})
		if state.rise:
			merge(result,{"power":state.rise,"energy":state.rise*2})
		if state.enchant>=0:
			merge(result,WEAVE[state.enchant])
		if state.plus==10 and gear!=null:
			merge(result,AWAKEN[DB.Regalia.base(gear.id)])
	return result

static func imbue(weapon: Resource, gear, state: Dictionary) -> Resource:
	var v := bonuses(gear,state,true)
	if gear!=null:
		weapon.id = gear.id
		weapon.title = gear.title
		weapon.rarity = gear.rarity
		if gear.icon in DB.Myths.ICONS:
			weapon.element = DB.Myths.ELEMENT[DB.Myths.ICONS.find(gear.icon)]
		elif gear.icon>=2000:
			weapon.element = DB.Stock.HOUSES[(gear.icon-2000)/30][1]
	weapon.rank = state.plus
	weapon.rarity += state.rise
	weapon.damage = (weapon.damage+v.get("force",0))*(1.0+growth(weapon.rank)*0.01)
	weapon.critical = minf(1,weapon.critical+v.get("edge",0)*0.01)
	weapon.reach += v.get("range",0)
	weapon.penetration = minf(1,weapon.penetration+v.get("pierce",0)*0.01)
	weapon.cooldown *= 1-v.get("cdr",0)*0.01
	weapon.vamp += v.get("vamp",0)
	weapon.push *= 1+v.get("impact",0)*0.01
	weapon.multiplier += v.get("crit_damage",0)*0.01
	weapon.windup /= 1+v.get("cadence",0)*0.01
	weapon.recovery /= 1+v.get("cadence",0)*0.01
	if state.enchant>=0:
		weapon.element = STONES[state.enchant]
	if state.path>=0:
		weapon.evolution = state.path
		weapon.title += " · "+BRANCHES[state.path]
	return weapon

static func reason(state: Dictionary, op: int, choice: int, weapon: bool, rarity: int, mastery: int) -> String:
	if op<0 or op>=(6 if weapon else 4) or choice<0 or choice>=[1,10,1,1,5,3][op]:
		return "Недоступно"
	if state.crafts>=1000000:
		return "Предел операций"
	match op:
		0:
			if state.plus>=(20 if weapon else 10):
				return "Максимальная закалка"
		1:
			if choice==state.enchant:
				return "Уже зачаровано"
		3:
			if rarity>=5:
				return "Высшая редкость"
		4:
			if state.plus<5:
				return "Нужна закалка +5"
			if choice==state.rune:
				return "Руна установлена"
		5:
			if state.plus<10 or mastery<10:
				return "Нужно +10 и мастерство 10"
			if state.path==choice:
				return "Ветвь активна"
	return ""

static func price(state: Dictionary, op: int, weapon: bool, rarity: int) -> Dictionary:
	var base: int = [12,26,10,45,38,120][op]
	var result := {"gold":base+state.plus*(7 if weapon else 6)+state.crafts*3+rarity*6}
	var step: int = state.plus/5
	match op:
		0:
			if weapon:
				result.ore = 1+step
			else:
				result.bone = 1+step
			if state.plus>=4:
				result.shard = step+1
			if state.plus>=9:
				result.soul = step+1
			if state.plus>=14 or (not weapon and state.plus==9):
				result.relic = 1
		1:
			result.soul = 2+step
			result.shard = 1+step
		2:
			result.dust = 1+step
		3:
			result.dust = 2+rarity
			result.shard = 1+rarity
			if rarity>=3:
				result.relic = rarity-2
		4:
			result.shard = 1+step
			result.ore = 2+step
		5:
			result.relic = 2
			result.soul = 6+step
	return result

static func change(state: Dictionary, op: int, choice: int, weapon: bool, rng: RandomNumberGenerator) -> void:
	match op:
		0: state.plus += 1
		1: state.enchant = choice
		2: roll(state,weapon,rng)
		3: state.rise += 1
		4: state.rune = choice
		5: state.path = choice
	state.crafts += 1
