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
var last_position := Vector2.ZERO
var saved_at := 0
var manual_at := 0
var incompatible := false

func setup(court: Node, path := "user://warden") -> void:
	var data := inspect(court,path)
	if not enabled:
		return
	if data:
		restore(data)
	hero.progress_changed.connect(mark)
	hero.bag.changed.connect(mark)
	world.checkpoint.connect(_checkpoint)
	last_position = hero.position

func detach() -> void:
	if hero and hero.progress_changed.is_connected(mark):
		hero.progress_changed.disconnect(mark)
		hero.bag.changed.disconnect(mark)
		world.checkpoint.disconnect(_checkpoint)
	enabled = false

# Read-only scan for hero selection. Never apply a different hero just to show a card.
func inspect(court: Node, path: String) -> Dictionary:
	world = court
	hero = world.player
	root = path
	enabled = true
	var slots := []
	var found := 0
	for suffix in ["0.sav","1.sav","-manual.sav"]:
		var file: String = root+suffix
		if FileAccess.file_exists(file):
			found += 1
			var data := read_slot(file)
			if data and _valid_snapshot(data):
				if suffix=="-manual.sav":
					manual_at = data.get("saved_at",0)
					data["_manual"] = true
				slots.append(data)
	if incompatible:
		enabled = false
		warning = "Профиль из новой версии. Запись отключена"
		return {}
	slots.sort_custom(func(a,b): return a.serial>b.serial)
	if slots:
		var latest: Dictionary = slots[0]
		sequence = latest.serial
		saved_at = latest.get("saved_at",0)
		if found>slots.size():
			warning = "Загружена ручная копия" if latest.has("_manual") else "Загружена резервная копия"
		return latest
	if found:
		enabled = false
		warning = "Ошибка профиля. Запись отключена"
	return {}

func _checkpoint() -> void:
	mark()
	wait = 0.0

# Creating a hero must never mutate the active profile before a successful write.
func write_first(state: Dictionary) -> bool:
	if not enabled or sequence or not _valid_snapshot(state):
		return false
	for suffix in ["0.sav","1.sav","-manual.sav"]:
		if FileAccess.file_exists(root+suffix):
			return false
	state.version = VERSION
	state.serial = 1
	state.saved_at = int(Time.get_unix_time_from_system())
	return _publish(root+"1.sav",var_to_bytes(state))

func mark() -> void:
	dirty = true

func tick(dt: float) -> void:
	if not enabled:
		return
	if world.arena.safe and hero.position!=last_position:
		mark()
	if not dirty:
		return
	wait -= dt
	if wait<=0 and not world.travelling:
		wait = 2.0
		save()

func read_slot(path: String, expected := "") -> Dictionary:
	var f := FileAccess.open(path,FileAccess.READ)
	if not f or f.get_length()<30 or f.get_length()>4000000:
		return {}
	var header := f.get_line()
	if expected and header!=expected:
		return {}
	var bytes := f.get_buffer(f.get_length()-f.get_position())
	if header!=MAGIC+" "+Marshalls.raw_to_base64(bytes).sha256_text():
		return {}
	var state = bytes_to_var(bytes)
	if not state is Dictionary or not state.get("version") is int:
		return {}
	if state.version>VERSION:
		incompatible = true
		return {}
	if state.version!=VERSION or not state.get("saved_at",0) is int:
		return {}
	if not state.get("serial") is int or state.serial<=0 or state.serial>=9223372036854775807:
		return {}
	return state

func _valid_world(state: Dictionary) -> bool:
	var areas = state.get("areas",["haven"])
	if not areas is Array or "haven" not in areas or areas.size()>world.TERRITORIES.size():
		return false
	for region in areas:
		if region not in world.TERRITORIES or areas.count(region)!=1:
			return false
	if not state.get("cleared",false) is bool or (state.get("cleared",false) and "necropolis" not in areas):
		return false
	if not state.get("forest_cleared",false) is bool or (state.get("forest_cleared",false) and "forest" not in areas):
		return false
	var victories = state.get("victories",[])
	if not victories is Array or victories.size()>world.Regions.IDS.size():
		return false
	for region in victories:
		if region not in world.Regions.IDS or region not in areas or victories.count(region)!=1:
			return false
	return state.get("position",world.HAVEN) is Vector2

func _valid_snapshot(state: Dictionary) -> bool:
	if not state.get("hero_name","Страж") is String or not valid_name(state.get("hero_name","Страж")):
		return false
	if not state.get("dye",0) is int or not state.get("eyes",0) is int:
		return false
	if state.get("dye",0) not in range(6) or state.get("eyes",0) not in range(4):
		return false
	if not _valid_world(state):
		return false
	if not world.chronicle.valid(state.get("chronicle",{})) or not world.friend.valid(state.get("friend",{})):
		return false
	if not state.get("career") is Dictionary or not state.get("bag") is Dictionary or not state.get("dry") is int:
		return false
	var settlement = state.get("town",{})
	var jobs = state.get("contracts",{})
	if not settlement is Dictionary or not jobs is Dictionary or not world.town.valid(settlement) or not world.contracts.valid(jobs):
		return false
	return hero.bag.valid(state.bag) and hero.career.valid(state.career)

static func valid_name(value: String) -> bool:
	if value.length()<1 or value.length()>14 or value.strip_edges()!=value:
		return false
	var rule := RegEx.create_from_string("^[А-Яа-яЁёA-Za-z][А-Яа-яЁёA-Za-z0-9 -]*$")
	return rule.search(value)!=null

func restore(state: Dictionary) -> bool:
	if not _valid_snapshot(state) or not hero.career.restore(state.career):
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
	hero.hero_name = state.get("hero_name","Страж")
	hero.view.set_colors(state.get("dye",0),state.get("eyes",0))
	hero.refresh_outfit()
	hero.outfit_changed.emit()
	world.town.restore(state.get("town",{}))
	world.contracts.restore(state.get("contracts",{}))
	world.run.loot.dry = clampi(state.dry,0,2)
	world.discovered = state.get("areas",["haven"]).duplicate()
	world.cleared = state.get("cleared",false)
	world.forest_cleared = state.get("forest_cleared",false)
	world.victories = state.get("victories",[]).duplicate()
	world.chronicle.restore(state.get("chronicle",{}))
	world.friend.restore(state.get("friend",{}))
	hero.recalculate()
	world.travel(true)
	hero.position = world.haven_position(state.get("position",world.HAVEN))
	world.camera.track(hero,Vector2i(640,540),Vector2i(1024,0))
	return true

func load_manual() -> bool:
	if not enabled or not manual_at or not world.arena.safe or world.travelling:
		return false
	var state := read_slot(root+"-manual.sav")
	if not state or not _valid_snapshot(state):
		warning = "Ручная копия недоступна"
		return false
	# Publish as a new generation so the next restart cannot undo the rollback.
	state.serial = sequence+1
	state.saved_at = int(Time.get_unix_time_from_system())
	if not _publish(root+str(state.serial%2)+".sav",var_to_bytes(state)):
		return false
	if not restore(state):
		return false
	_committed(state)
	return true

func _committed(state: Dictionary) -> void:
	sequence = state.serial
	saved_at = state.saved_at
	last_position = hero.position
	dirty = false
	warning = ""

func save(manual := false) -> bool:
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
	state.hero_name = hero.hero_name
	state.dye = hero.view.dye
	state.eyes = hero.view.eyes
	state.town = world.town.snapshot()
	state.contracts = world.contracts.snapshot()
	state.areas = world.discovered.duplicate()
	state.cleared = world.cleared
	state.forest_cleared = world.forest_cleared
	state.victories = world.victories.duplicate()
	state.chronicle = world.chronicle.data.duplicate(true)
	state.friend = world.friend.snapshot()
	state.position = world.haven_position(hero.position) if world.arena.safe else world.HAVEN
	state.saved_at = int(Time.get_unix_time_from_system())
	if not _valid_snapshot(state):
		warning = "Не удалось проверить сохранение"
		return false
	var bytes := var_to_bytes(state)
	var path := root+str((sequence+1)%2)+".sav"
	if not _publish(path,bytes):
		return false
	_committed(state)
	if manual:
		if not _publish(root+"-manual.sav",bytes):
			warning = "Автосохранение готово. Ошибка ручной копии"
			return false
		manual_at = saved_at
	return true

func _publish(path: String, bytes: PackedByteArray) -> bool:
	var temp := path+".tmp"
	var f := FileAccess.open(temp,FileAccess.WRITE)
	if not f:
		warning = "Ошибка записи прогресса"
		return false
	var header := MAGIC+" "+Marshalls.raw_to_base64(bytes).sha256_text()
	f.store_line(header)
	f.store_buffer(bytes)
	f.close()
	if read_slot(temp,header).is_empty():
		warning = "Повреждение новой копии"
		return false
	if DirAccess.rename_absolute(temp,path)!=OK:
		warning = "Ошибка замены файла прогресса"
		return false
	return true
