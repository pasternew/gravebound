extends RefCounted

const Profile = preload("res://progression/profile.gd")
const Arsenal = preload("res://combat/arsenal.gd")
const PATHS := ["","-b-","-c-"]
const ROLES := ["Воин","Маг","Убийца","Стрелок","Призыватель","Защитник"]
const WEAPONS := [0,23,3,18,25,17]
const SPELLS := [[0,7,12,30],[1,10,16,2],[22,25,28,14],[42,45,53,43],[18,48,20,19],[30,36,32,41]]
const GEAR := ["hood","linen","pants","shoes","pack"]
var game: Node
var initial := {}
var prefix := ""
var cards: Array[Dictionary] = []
var slot := 0

func setup(parent: Node, base_path: String) -> void:
	game = parent
	prefix = base_path
	var h: Node = game.world.player
	initial = {"career":h.career.snapshot(),"bag":h.bag.snapshot(),"dry":0}
	scan()
	for i in cards.size():
		if cards[i].stamp>cards[slot].stamp:
			slot = i
	switch_to(slot)

func scan() -> void:
	cards.clear()
	for suffix in PATHS:
		var reader := Profile.new()
		var state := reader.inspect(game.world,prefix+suffix)
		cards.append({"profile":state,"blocked":not reader.enabled,"stamp":reader.saved_at if state else -1})

func switch_to(index: int) -> bool:
	if game.started or index<0 or index>=PATHS.size():
		return false
	game.profile.detach()
	game.profile = Profile.new()
	slot = index
	game.profile.setup(game.world,prefix+PATHS[index])
	return game.profile.enabled and game.profile.sequence>0

func create(index: int, hero_name: String, role: int, dye: int, eyes: int, dressed: bool) -> bool:
	if game.started or index not in range(PATHS.size()) or role not in range(ROLES.size()):
		return false
	var writer := Profile.new()
	if writer.inspect(game.world,prefix+PATHS[index]) or not writer.enabled:
		return false
	var state := initial.duplicate(true)
	state.hero_name = hero_name
	state.dye = dye
	state.eyes = eyes
	state.career.loadout = SPELLS[role].duplicate()
	var kind: int = WEAPONS[role]
	var style: int = Arsenal.make(kind).style
	var bag: Dictionary = state.bag
	bag.classes[style] = kind
	bag.active = style
	if style:
		bag.secondary = style
	if dressed:
		var inv = game.world.player.bag
		for id in GEAR:
			var src: int = bag.cells.find(id)
			var dest: int = inv.BAG+inv.DB.ITEMS[id].slot
			bag.cells[dest] = id
			bag.mods[dest] = bag.mods[src]
			bag.cells[src] = ""
			bag.mods[src] = {}
	if not writer.write_first(state):
		return false
	scan()
	return switch_to(index)
