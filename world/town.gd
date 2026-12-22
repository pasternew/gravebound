extends RefCounted

const DB = preload("res://items/catalog.gd")
const Forge = preload("res://items/tempering.gd")
const BUILDINGS := ["Кузница","Ателье","Аптека","Оружейная","Музей"]
# Each new tier adds stock and a blueprint rather than replacing earlier offers.
const STOCK := [
	[["ore","hide"],["mail","boots"],["helm","greaves"]],
	[["linen","hood","pants"],["cloak","gloves"],["tunic","kilt"]],
	[["heal","blue"],["green"],["elixir"]],
	[["blade","quiver"],["sabre","wand"],["longbow"]],
	[["bone","dust"],["shard","ring"],["soul","mask"]]
]
const RECIPES := [
	[["greaves",{"ore":3,"bone":5}],["ribs",{"ore":6,"soul":2}],["thunder",{"ore":10,"relic":1}]],
	[["vest",{"bone":4,"dust":1}],["frost",{"dust":5,"shard":2}],["mantle",{"soul":6,"relic":1}]],
	[["heal",{"bone":2}],["green",{"bone":3,"dust":1}],["elixir",{"shard":1,"dust":2}]],
	[["sabre",{"ore":2,"dust":1}],["wand",{"shard":2,"bone":3}],["longbow",{"ore":6,"shard":3}]],
	[["lantern",{"soul":1,"bone":4}],["plague",{"soul":2,"shard":3}],["amulet",{"shard":7,"relic":1}]]
]
const FOREST_COST := [{"wood":3,"leather":1},{"wood":5,"leather":3},{"wood":8,"leather":5}]
const PRICES := {"wood":6,"leather":9,"bone":5,"ore":11,"dust":13,"shard":25,"soul":35,"relic":140,"blue":10,"heal":9,"green":15,"elixir":30}
const VALUE := [30,55,110,220,440,880]
const SHORT := {"wood":"Дерево","leather":"Кожа","bone":"Кость","ore":"Руда","dust":"Пыль","shard":"Крист.","soul":"Душа","relic":"Осколок","gold":"Золото"}
const MAX_COUNT := 2147483647
var levels := [1,1,1,1,1]
var vault: Array = []
var world: Node
var bag
var busy := false

func setup(court: Node) -> void:
	world = court
	bag = court.player.bag

func snapshot() -> Dictionary:
	return {"levels":levels.duplicate(),"vault":vault.duplicate(true)}

func valid(data: Dictionary) -> bool:
	if not data:
		return true
	if not data.get("levels") is Array or data.levels.size()!=5 or not data.get("vault") is Array:
		return false
	for n in data.levels:
		if not n is int or n<1 or n>3:
			return false
	var stacks := {}
	for entry in data.vault:
		if not entry is Dictionary or not entry.get("id") is String or not entry.get("mods") is Dictionary:
			return false
		var item = DB.ITEMS.get(entry.id)
		if not item or item.slot==-3 or not entry.get("qty") is int or entry.qty<1 or entry.qty>MAX_COUNT:
			return false
		if item.slot>=0:
			if entry.qty!=1 or not Forge.valid(entry.mods,item.style>=0,item.rarity):
				return false
		elif entry.mods or stacks.has(entry.id):
			return false
		else:
			stacks[entry.id] = true
	return true

func restore(data: Dictionary) -> bool:
	if not valid(data):
		return false
	levels = data.get("levels",[1,1,1,1,1]).duplicate()
	vault = data.get("vault",[]).duplicate(true)
	return true

func _price(id: String) -> int:
	if DB.ITEMS[id].icon>=3000:
		var recipe := DB.Stock.refine(DB.ITEMS[id].icon)
		return PRICES[recipe[0]]*recipe[1]
	return PRICES.get(id,VALUE[DB.ITEMS[id].rarity])

func _space(id: String, qty: int) -> bool:
	return (bag.bag_index(id)>=0 or bag.empty()>=0) and bag.total(id)<=MAX_COUNT-qty

func _description(id: String, state: Dictionary) -> String:
	var item: Resource = DB.ITEMS[id]
	var stats: Dictionary = Forge.bonuses(item,state,item.style>=0)
	var parts := PackedStringArray()
	if state.get("enchant",-1)>=0:
		parts.append(Forge.ELEMENT[state.enchant])
	if state.get("rune",-1)>=0:
		parts.append(Forge.RUNES[state.rune])
	if state.get("path",-1)>=0:
		parts.append(Forge.BRANCHES[state.path])
	for key in stats:
		parts.append("%s %+d"%[DB.LABELS[key],stats[key]])
	var desc := " • ".join(parts)
	if id in ["wood","leather"]:
		return "Добыча из Забытого леса. Оружейник использует её для создания лесного оружия."
	if item.slot==-2:
		if item.icon>=3000:
			var recipe := DB.Stock.refine(item.icon)
			return "Обработайте в рюкзаке в убежище. Получите %s ×%d."%[DB.ITEMS[recipe[0]].title,recipe[1]]
		return "Материал для кузницы, мастерских и развития поселения."
	return desc if desc.length()<=100 else desc.left(97)+"…"

func _row(id: String, state: Dictionary, qty: int, verb: String) -> Dictionary:
	var item: Resource = DB.ITEMS[id]
	var rank: int = item.rarity+state.get("rise",0)
	var title: String = item.title
	if state.get("plus",0)>0:
		title += " +%d"%state.plus
	if qty>1:
		title += " ×%d"%qty
	return {"id":id,"title":title,"description":_description(id,state),"progress":"С собой  %d"%bag.total(id),
		"reward":"","action":verb,"category":DB.RANKS[rank] if item.slot>=0 else ("Зелье" if item.slot==-1 else "Материал"),
		"rarity":rank,"reason":"","confirm":false,"qty":qty,"mods":state.duplicate()}

func _block(row: Dictionary, why: String) -> void:
	row.action = ""
	row.reason = why

func _bill(row: Dictionary, prices: Dictionary) -> void:
	var parts := PackedStringArray()
	var missing := ""
	for key in prices:
		parts.append("%d зол."%prices[key] if key=="gold" else "%s×%d"%[SHORT[key],prices[key]])
		if not missing and bag.total(key)<prices[key]:
			missing = "%s   %d / %d"%[DB.ITEMS[key].title,bag.total(key),prices[key]]
	row.reward = " · ".join(parts)
	row.bill = prices
	if missing:
		_block(row,"Не хватает   ·   "+missing)

func _trade(npc: int, mode: int) -> Array:
	var result := []
	var level: int = levels[npc]
	if mode==3:
		var row := _row("ore",{},1,"Улучшить")
		row.title = BUILDINGS[npc]
		row.category = "Развитие поселения"
		row.progress = "Уровень %d / 3"%level
		row.description = "Открыты все товары и рецепты."
		if level==3:
			_block(row,"Высший уровень")
		else:
			var products := PackedStringArray()
			for id in STOCK[npc][level]:
				products.append(DB.ITEMS[id].title)
			row.description = "В продаже — %s. Рецепт — %s."%[", ".join(products),DB.ITEMS[RECIPES[npc][level][0]].title]
			if npc==3:
				row.description = "Товары — %s. Чертежи — %s и %s."%[", ".join(products),DB.ITEMS[RECIPES[npc][level][0]].title,DB.ITEMS[DB.FOREST[level]].title]
			_bill(row,{"gold":90,"bone":6,"ore":2} if level==1 else {"gold":220,"ore":6,"soul":3})
		return [row]
	for tier in range(level-1,-1,-1):
		var recipe: Array = RECIPES[npc][tier]
		var offers: Array = [recipe[0]] if mode==2 else STOCK[npc][tier]
		if npc==3 and mode==2:
			offers.append(DB.FOREST[tier])
		for id in offers:
			var row := _row(id,{},1,"Создать" if mode==2 else "Купить")
			var bill := {"gold":_price(id)}
			if mode==2:
				bill.gold = ceili(_price(id)*0.45)
				bill.merge(FOREST_COST[tier] if id in DB.FOREST else recipe[1])
			_bill(row,bill)
			if not _space(id,1):
				_block(row,"Нет места в рюкзаке")
			result.append(row)
	return result

func _find_stack(id: String) -> int:
	for i in vault.size():
		if vault[i].id==id:
			return i
	return -1

func _carried(store: bool) -> Array:
	var result := []
	for i in bag.BAG:
		var id: String = bag.cells[i]
		if not id:
			continue
		var qty: int = bag.counts.get(id,1)
		var variants: Array = [bag.upgrades[i]]
		variants.append_array(bag.copies.get(id,[]))
		var grouped := {}
		for j in variants.size():
			var state: Dictionary = variants[j]
			if grouped.has(state):
				grouped[state].amount += 1
				grouped[state].progress = "Одинаковых  %d"%grouped[state].amount
				continue
			var row := _row(id,state,qty,"Положить" if store else "Продать")
			row.index = i
			row.copy = j
			row.amount = 1
			row.confirm = not store
			if store:
				row.reward = "На склад  ×%d"%qty
				var stack := _find_stack(id)
				if not state and stack>=0 and vault[stack].qty>MAX_COUNT-qty:
					_block(row,"Слишком много предметов")
			else:
				row.price = maxi(1,_price(id)/4)+state.get("plus",0)*2+state.get("rise",0)*5
				row.reward = "+%d зол. за 1 шт."%row.price
				if bag.gold>MAX_COUNT-row.price:
					_block(row,"Кошелёк полон")
			grouped[state] = row
			result.append(row)
	result.sort_custom(func(a,b): return a.rarity>b.rarity if a.rarity!=b.rarity else a.title<b.title)
	return result

func rows(npc: int, mode: int) -> Array:
	if not world.arena.safe or npc<0 or npc>5 or mode<0 or mode>3:
		return []
	if npc<5:
		return _carried(false) if mode==1 else _trade(npc,mode)
	if mode==1:
		return _carried(true)
	var result := []
	if mode==0:
		var grouped := {}
		for i in vault.size():
			var entry: Dictionary = vault[i]
			if grouped.has(entry):
				grouped[entry].amount += 1
				grouped[entry].progress = "Одинаковых  %d"%grouped[entry].amount
				continue
			var row := _row(entry.id,entry.mods,entry.qty,"Забрать")
			row.index = i
			row.amount = 1
			grouped[entry] = row
			row.reward = "В рюкзак  ×%d"%entry.qty
			if not _space(entry.id,entry.qty):
				_block(row,"Нет места в рюкзаке")
			result.append(row)
	return result

func _remove(row: Dictionary, qty: int) -> void:
	if not row.mods:
		bag._remove(row.id,qty)
	elif row.copy==0:
		bag.cells[row.index] = ""
		bag.upgrades[row.index] = {}
		bag._refill(row.id)
	else:
		bag.copies[row.id].remove_at(row.copy-1)
		if bag.copies[row.id].is_empty():
			bag.copies.erase(row.id)

func _withdraw(index: int) -> void:
	var entry: Dictionary = vault.pop_at(index)
	var slot: int = bag.bag_index(entry.id)
	if not entry.mods:
		if slot<0:
			bag.cells[bag.empty()] = entry.id
		bag.counts[entry.id] = bag.counts.get(entry.id,0)+entry.qty
	elif slot<0:
		slot = bag.empty()
		bag.cells[slot] = entry.id
		bag.upgrades[slot] = entry.mods
	else:
		if not bag.copies.has(entry.id):
			bag.copies[entry.id] = []
		bag.copies[entry.id].append(entry.mods)
		bag.best_first(entry.id)

func act(npc: int, mode: int, index: int) -> String:
	if busy or world.travelling or not world.arena.safe:
		return "Недоступно сейчас"
	var offers := rows(npc,mode)
	if index<0 or index>=offers.size():
		return "Нет такого предложения"
	var row: Dictionary = offers[index]
	if not row.action:
		return row.reason
	busy = true
	var message := ""
	if npc==5:
		if mode==0:
			_withdraw(row.index)
			message = "Вещь в рюкзаке"
		else:
			_remove(row,row.qty)
			var stack := _find_stack(row.id)
			if stack>=0 and not row.mods:
				vault[stack].qty += row.qty
			else:
				vault.append({"id":row.id,"qty":row.qty,"mods":row.mods})
			message = "Вещь на складе"
	elif mode==1:
		_remove(row,1)
		bag.gold += row.price
		message = "Продано за %d зол."%row.price
	else:
		for key in row.bill:
			if key=="gold":
				bag.gold -= row.bill.gold
			else:
				bag._consume_material(key,row.bill[key])
		if mode==3:
			levels[npc] += 1
			message = "Здание улучшено"
		else:
			bag.add(row.id)
			message = "Создано" if mode==2 else "Куплено"
	if npc==5 or mode in [1,3]:
		bag.changed.emit()
	world.player.progress_changed.emit()
	busy = false
	return message
