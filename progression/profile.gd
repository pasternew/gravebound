extends RefCounted

# A successful write replaces only the older slot. Gameplay never deserializes objects.
const VERSION := 1
const MAGIC := "Gravebound/1"
var root := "user://warden"
var sequence := 0
var hero: Node
var world: Node
var dirty := false
var wait := 0.0
var enabled := false
var warning := ""

func setup(court: Node, path := "user://warden") -> void:
	world = court
	hero = world.player
	root = path
	enabled = true
	var slots := []
	var found := 0
	for i in 2:
		var file := root+str(i)+".sav"
		if FileAccess.file_exists(file):
			found += 1
			var data := read_slot(file)
			if data:
				slots.append(data)
	slots.sort_custom(func(a,b): return a.serial>b.serial)
	for data in slots:
		if restore(data):
			sequence = data.serial
			if found>slots.size() or data.serial<slots[0].serial:
				warning = "Загружена резервная копия"
			break
	if found and sequence==0:
		enabled = false
		warning = "Ошибка профиля. Запись отключена"
		return
	hero.progress_changed.connect(mark)
	hero.bag.changed.connect(mark)

func mark() -> void:
	dirty = true

func tick(dt: float) -> void:
	if not enabled or not dirty:
		return
	wait -= dt
	if wait<=0 and not world.travelling:
		wait = 2.0
		save()

func read_slot(path: String) -> Dictionary:
	var f := FileAccess.open(path,FileAccess.READ)
	if not f or f.get_length()<30 or f.get_length()>4000000:
		return {}
	var header := f.get_line()
	var bytes := f.get_buffer(f.get_length()-f.get_position())
	if header!=MAGIC+" "+Marshalls.raw_to_base64(bytes).sha256_text():
		return {}
	var state = bytes_to_var(bytes)
	if not state is Dictionary or not state.get("version") is int or state.version!=VERSION:
		return {}
	if not state.get("serial") is int or state.serial<=0:
		return {}
	return state

func restore(state: Dictionary) -> bool:
	if not state.get("career") is Dictionary or not state.get("bag") is Dictionary or not state.get("dry") is int:
		return false
	var settlement = state.get("town",{})
	var jobs = state.get("contracts",{})
	if not settlement is Dictionary or not jobs is Dictionary or not world.town.valid(settlement) or not world.contracts.valid(jobs):
		return false
	if not hero.bag.valid(state.bag) or not hero.career.restore(state.career):
		return false
	if not hero.bag.restore(state.bag):
		return false
	# Earlier version 1 saves have no cosmetic overrides. Invalid styles never
	# discard an otherwise valid profile or create new items.
	hero.looks.fill("")
	var looks = state.get("looks",[])
	if looks is Array and looks.size()==hero.looks.size():
		for slot in looks.size():
			if looks[slot] is String:
				hero.looks[slot] = looks[slot]
	hero.refresh_outfit()
	world.town.restore(settlement)
	world.contracts.restore(jobs)
	world.run.loot.dry = clampi(state.dry,0,2)
	world.travel(true)
	return true

func save() -> bool:
	if not enabled:
		return false
	var bag: Dictionary = hero.bag.snapshot()
	# Loading restarts at home. Snapshot the death penalty without mutating a live run.
	for id in hero.bag.unsecured:
		var loss := ceili(hero.bag.unsecured[id]*0.5)
		while loss>0 and bag.reserve.has(id):
			bag.reserve.erase(id)
			loss -= 1
		if loss>0:
			bag.counts[id] -= loss
			if bag.counts[id]<=0:
				bag.counts.erase(id)
				bag.cells[bag.cells.find(id)] = ""
	var state := {"version":VERSION,"serial":sequence+1,"career":hero.career.snapshot(),"bag":bag,"dry":world.run.loot.dry}
	state.looks = hero.looks.duplicate()
	state.town = world.town.snapshot()
	state.contracts = world.contracts.snapshot()
	if not hero.bag.valid(bag) or not hero.career.valid(state.career) or not world.town.valid(state.town) or not world.contracts.valid(state.contracts):
		warning = "Не удалось проверить сохранение"
		return false
	var bytes := var_to_bytes(state)
	var path := root+str((sequence+1)%2)+".sav"
	var f := FileAccess.open(path,FileAccess.WRITE)
	if not f:
		warning = "Ошибка записи прогресса"
		return false
	f.store_line(MAGIC+" "+Marshalls.raw_to_base64(bytes).sha256_text())
	f.store_buffer(bytes)
	f.close()
	if read_slot(path).get("serial")!=sequence+1:
		warning = "Повреждение новой копии"
		return false
	sequence += 1
	dirty = false
	warning = ""
	return true
