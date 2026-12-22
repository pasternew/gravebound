extends RefCounted

# Independent of passive career milestones. Only accepted board jobs receive
# expedition events. A completed objective must be claimed back in the haven.
enum Job { SEAL, ELITE, KING, ARCHERS, HOUNDS, ORE, SPEED, FLAWLESS, TIMBER, SECRET, ELDER }
const K = preload("res://run/enemy.gd").Kind
const TYPES := ["Сюжет","Контракт","Испытание"]
const ICONS := ["ring","helm","crown","longbow","bone","ore","wisp","veil","wood","oakstaff","hartmask"]
const TARGETS := [1,3,1,4,8,8,1,1,6,1,1]
const GOLD := [45,80,150,35,40,30,180,250,35,75,120]
const XP := [50,90,160,40,45,35,140,200,45,100,150]
const TITLES := [
	"Печать дозора","Чёрная стража","Без короны",
	"Сломанные стрелы","Голодная стая","Лунный металл",
	"До третьего удара","Нетронутый","Смола для Брана","За огоньком","Сердце дубравы"
]
const OBJECTIVES := [
	"После второй волны откройте сундук в центре погоста. На крышке осталась печать дозора.",
	"По следу печати найдите и убейте трёх элитных врагов на погосте. Они охраняют путь к трону.",
	"Победите Короля костей на погосте, чтобы освободить павших дозорных.",
	"Убейте четырёх лучников на погосте. Отряд должен пройти через кладбище без потерь.",
	"Убейте восемь гончих на погосте. Призванные Королём звери не в счёт.",
	"Подберите 8 единиц лунной руды на погосте. Чаще всего она выпадает из латников.",
	"Завершите бой с Королём костей за 90 секунд с начала забега или быстрее.",
	"Победите Короля костей, не потеряв здоровье с момента появления босса.",
	"Подберите 6 единиц древесины с поверженных врагов в Забытом лесу.",
	"На первом ярусе корней ищите голубые искры у края зала. Зачистите тайник.",
	"Спуститесь под Забытый лес и победите Древня у сердца дубравы."
]
var world: Node
var hero: Node
# Missing keys are unclaimed, 0..target active/ready, target+1 claimed.
var progress := {}
var wounded := false

func setup(court: Node) -> void:
	world = court
	hero = world.player
	hero.vitals.damaged.connect(_on_damage)

func _on_damage(_amount: float) -> void:
	if world.run.stage==world.run.Stage.BOSS:
		wounded = true

func _type(i: int) -> int:
	if i>=Job.TIMBER:
		return [1,2,0][i-Job.TIMBER]
	return 0 if i<=Job.KING else (1 if i<=Job.ORE else 2)

func _locked(i: int) -> bool:
	return i in [Job.ELITE,Job.KING] and progress.get(i-1,-1)<=TARGETS[i-1]

func rows() -> Array:
	var result := []
	for i in TARGETS.size():
		var current: int = progress.get(i,-1)
		var status := ""
		var action := ""
		if _locked(i):
			status = "Сначала «%s»"%TITLES[i-1]
		elif current<0:
			status = "Доступно"
			action = "Принять"
		elif current<TARGETS[i]:
			status = "В работе   %d / %d"%[current,TARGETS[i]]
		elif current==TARGETS[i]:
			status = "Готово к сдаче"
			action = "Забрать награду"
		else:
			status = "Завершено"
		var reason := ""
		if not action:
			reason = "Цель ещё не достигнута" if current>=0 and current<TARGETS[i] else status
		result.append({"title":TITLES[i],"description":OBJECTIVES[i],"progress":status,"id":ICONS[i],"reason":reason,
			"reward":"%d зол.   ·   %d опыта"%[GOLD[i],XP[i]],"action":action,"category":TYPES[_type(i)]})
	return result

func ready_count() -> int:
	var ready := 0
	for i in progress:
		if progress[i]==TARGETS[i]:
			ready += 1
	return ready

func act(i: int) -> String:
	if not world.arena.safe or world.travelling:
		return "Только в поселении"
	if i<0 or i>=TARGETS.size() or _locked(i):
		return "Пока недоступно"
	if not progress.has(i):
		progress[i] = 0
		hero.progress_changed.emit()
		return "Задание принято"
	if progress[i]!=TARGETS[i]:
		return "Награда недоступна"
	if hero.bag.gold>2147483647-GOLD[i]:
		return "Кошелёк полон"
	# Consume the claim before any callback can re-enter it.
	if _type(i)==1:
		progress.erase(i)
	else:
		progress[i] += 1
	hero.bag.add("gold",GOLD[i])
	hero.gain_xp(XP[i])
	hero.progress_changed.emit()
	return "Получено %d зол. и %d опыта"%[GOLD[i],XP[i]]

func advance(i: int, amount := 1) -> void:
	if world.arena.safe or not progress.has(i) or progress[i]>=TARGETS[i] or amount<=0:
		return
	progress[i] = mini(progress[i]+amount,TARGETS[i])
	if progress[i]==TARGETS[i]:
		hero.bag.notice.emit("Выполнено • "+TITLES[i],3)
	hero.progress_changed.emit()

func kill(kind: int, elite: bool) -> void:
	if world.run.forest:
		return
	if elite:
		advance(Job.ELITE)
	if kind==K.ARCHER:
		advance(Job.ARCHERS)
	elif kind==K.HOUND:
		advance(Job.HOUNDS)

func victory() -> void:
	if world.run.forest:
		advance(Job.ELDER)
		return
	advance(Job.KING)
	if world.run.elapsed<=90.0:
		advance(Job.SPEED)
	if not wounded:
		advance(Job.FLAWLESS)

func snapshot() -> Dictionary:
	return progress.duplicate()

func valid(data: Dictionary) -> bool:
	for i in data:
		if not i is int or i<0 or i>=TARGETS.size() or not data[i] is int:
			return false
		if data[i]<0 or data[i]>TARGETS[i]+int(_type(i)!=1):
			return false
		if i in [Job.ELITE,Job.KING] and data.get(i-1,-1)!=TARGETS[i-1]+1:
			return false
	return true

func restore(data: Dictionary) -> bool:
	if not valid(data):
		return false
	progress = data.duplicate()
	wounded = false
	return true
