extends RefCounted

const ATTRIBUTES := ["Сила","Ловкость","Интеллект","Живучесть","Выносливость","Удача"]
const EFFECTS := ["Физ. урон +2%, толчок +1%","Спешка +1%, каждые 3 — крит +1%","Мана +3, магия +2%","HP +4, каждые 6 — броня +1","Силы +3, восстановление +1","Удача +1, радиус сбора +2"]
const JOBS := ["Скелеты","Элита","Король костей"]
const GOALS := [12,4,1]
const REWARDS := [45,80,150]
var hero: Node
var chronicle
var attributes := [0,0,0,0,0,0]
var training := 0
var jobs := [0,0,0]
var completed := [0,0,0]
var practice := PackedInt32Array()
var bonuses := {}
var loadout := [0,7,12,30]
var ranks := PackedInt32Array()

func setup(actor: Node) -> void:
	hero = actor
	practice.resize(30)
	ranks.resize(60)
	ranks.fill(1)

func required(level: int) -> int:
	return 100+(level-1)*15+int(pow(level-1,2)/4)

func award(amount: int) -> void:
	if amount<=0 or hero.level>=100:
		return
	hero.xp += amount
	var old: int = hero.level
	while hero.level<100 and hero.xp>=required(hero.level):
		hero.xp -= required(hero.level)
		hero.level += 1
	if hero.level==100:
		hero.xp = 0
	if old!=hero.level:
		hero.recalculate()
		hero.vitals.heal((hero.level-old)*5)
		hero.combat.field.sound.play(&"level")
		hero.combat.field.effects.rise(hero.position,hero.combat.field.GOLD,true)
		hero.bag.notice.emit("Уровень %d   •   Получены очки"%hero.level,4)
	hero.progress_changed.emit()

func train(index: int) -> void:
	if index<0 or index>=4 or training & (1<<index):
		return
	training |= 1<<index
	award(25)

func contract(index: int) -> void:
	if index<0 or index>=jobs.size():
		return
	jobs[index] += 1
	if jobs[index]>=GOALS[index]:
		jobs[index] = 0
		completed[index] += 1
		award(REWARDS[index])
		hero.bag.notice.emit("Контракт • %s   +%d XP"%[JOBS[index],REWARDS[index]],3)
	hero.progress_changed.emit()

func points() -> int:
	var left: int = (hero.level-1)*3
	for n in attributes:
		left -= n
	return left

func allocate(i: int, n := 1) -> bool:
	if i<0 or i>=6 or n<=0 or points()<n or attributes[i]+n>60:
		return false
	attributes[i] += n
	hero.recalculate()
	return true

func reset() -> void:
	if hero.combat.field.safe:
		attributes.fill(0)
		hero.recalculate()

func threshold(rank: int) -> int:
	return (rank-1)*(rank+6)/2

func mastery(kind: int) -> int:
	if kind<0 or kind>=practice.size():
		return 1
	var rank := 1
	while rank<100 and practice[kind]>=threshold(rank+1):
		rank += 1
	return rank

func train_weapon(kind: int) -> void:
	if kind<0 or kind>=30 or practice[kind]>=threshold(100):
		return
	var before := mastery(kind)
	practice[kind] += 1
	if mastery(kind)>before:
		hero.bag.notice.emit("Мастерство   •   %d"%mastery(kind),2)
	hero.progress_changed.emit()

func recalculate() -> void:
	var a := attributes
	bonuses = {"physical":a[0]*2,"push":a[0],"haste":a[1],"crit":int(a[1]/3),"mana":a[2]*3,
		"magic":a[2]*2,"hp":a[3]*4,"armor":int(a[3]/6),"energy":a[4]*3,"luck":a[5],"radius":a[5]*2}
	for source in [hero.bag.bonuses,hero.tree.bonuses(),hero.draft.bonuses()]:
		for key in source:
			bonuses[key] = bonuses.get(key,0)+source[key]
	var stats: Node = hero.vitals
	if hero.level>=100 and chronicle:
		var mastery_rank: int = chronicle.data.get("mastery",0)/2500
		bonuses.power = bonuses.get("power",0)+mini(50,mastery_rank)
	stats.max_health = maxf(1,100+(hero.level-1)*5+hero.bonus("hp"))
	stats.max_mana = 100+hero.bonus("mana")
	stats.max_stamina = 100+hero.bonus("energy")
	stats.stamina_per_second = 32+a[4]
	stats.health = stats.max_health if hero.combat.field.safe else minf(stats.health,stats.max_health)
	stats.mana = minf(stats.mana,stats.max_mana)
	stats.stamina = minf(stats.stamina,stats.max_stamina)
	hero.hurtbox.armor = hero.bonus("armor")
	stats.changed.emit()
	hero.progress_changed.emit()

# Shared by the combat resolver and build previews. Target-specific reductions,
# execution and damage against undead are resolved on contact only.
func outgoing(element: StringName, kind: int, ability: bool, minion: bool) -> float:
	var pct: int = hero.bonus("power")+hero.bonus("physical" if element==&"physical" else "magic")
	if element!=&"physical":
		pct += hero.bonus(str(element))
	if ability:
		pct += hero.bonus("ability")
	elif kind>=0:
		pct += hero.bonus("melee" if kind<18 or kind==29 else "ranged")
	if minion:
		pct += hero.bonus("summon")
	if hero.vitals.health<hero.vitals.max_health*0.4:
		pct += hero.bonus("berserk")
	return 1.0+pct*0.01

func weapon_power(w: Resource) -> float:
	return w.damage*outgoing(w.element,w.kind,false,false)*(1.1 if mastery(w.kind)>=25 else 1.0)

func crit_chance(w: Resource) -> float:
	return minf(1.0,w.critical+hero.bonus("crit")*0.01)

func equip_spell(i: int, slot: int) -> bool:
	if not hero.combat.field.safe or i<0 or i>=60 or slot<0 or slot>=4:
		return false
	var old := loadout.find(i)
	if old>=0:
		loadout[old] = loadout[slot]
	loadout[slot] = i
	hero.progress_changed.emit()
	return true

func study(i: int) -> bool:
	if not hero.combat.field.safe or i<0 or i>=60 or ranks[i]>=5 or hero.level<ranks[i]*3:
		return false
	var price := ranks[i]*40
	if hero.bag.gold<price:
		return false
	hero.bag.gold -= price
	ranks[i] += 1
	hero.bag.changed.emit()
	hero.progress_changed.emit()
	return true

func snapshot() -> Dictionary:
	return {"level":hero.level,"xp":hero.xp,"training":training,"practice":practice.duplicate(),
		"attributes":attributes.duplicate(),"jobs":jobs.duplicate(),"completed":completed.duplicate(),
		"loadout":loadout.duplicate(),"ranks":ranks.duplicate(),"skills":hero.tree.export_data()}

func valid(data: Dictionary) -> bool:
	for key in ["level","xp","training"]:
		if not data.get(key) is int:
			return false
	var level: int = data.level
	if level<1 or level>100 or data.xp<0 or data.xp>=required(level) or data.training not in range(16) or (level==100 and data.xp!=0):
		return false
	for spec in [["attributes",6,0,60],["jobs",3,0,12],["completed",3,0,10000000],["loadout",4,0,59],
			["practice",30,0,threshold(100)],["ranks",60,1,5]]:
		var v = data.get(spec[0])
		if typeof(v)!=(TYPE_PACKED_INT32_ARRAY if spec[0] in ["practice","ranks"] else TYPE_ARRAY) or v.size()!=spec[1]:
			return false
		for n in v:
			if not n is int or n<spec[2] or n>spec[3]:
				return false
	var spent := 0
	for n in data.attributes:
		spent += n
	for i in 3:
		if data.jobs[i]>=GOALS[i]:
			return false
	for i in data.loadout:
		if data.loadout.count(i)!=1:
			return false
	for rank in data.ranks:
		if level<(rank-1)*3:
			return false
	return spent<=3*(level-1) and data.get("skills") is Array and hero.tree.valid(data.skills,level)

func restore(data: Dictionary) -> bool:
	if not valid(data):
		return false
	hero.level = data.level
	hero.xp = data.xp
	training = data.training
	practice = data.practice.duplicate()
	attributes = data.attributes.duplicate()
	jobs = data.jobs.duplicate()
	completed = data.completed.duplicate()
	loadout = data.loadout.duplicate()
	ranks = data.ranks.duplicate()
	# The tree's changed signal recalculates only after restoring the full build.
	return hero.tree.restore(data.skills)
