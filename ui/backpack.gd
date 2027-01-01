extends "res://ui/panel.gd"

const DB = preload("res://items/catalog.gd")
const Forge = preload("res://items/tempering.gd")
const FIT := Rect2(21,304,82,28)
const BEST := Rect2(105,304,113,28)
const PREVIOUS := Rect2(492,54,23,23)
const NEXT := Rect2(595,54,23,23)
var order: Array = []
const REGION := Rect2(241,13,85,26)
var region := 0
var copy_numbers := {}
const EXIT := Rect2(596,13,28,26)
const USE := Rect2(492,249,126,30)
const BREAK := Rect2(492,282,126,30)
const FETCH := Rect2(447,13,136,26)
const SMITH := Rect2(126,13,112,26)
const GHOSTS := [0,1,2,3,4,5,6,7,8,9,10,11]
var bag
var hero: Node
var rects: Array[Rect2] = []
var cursor := Vector2.ZERO
var selected := 0
var hover := -1
var source := -1
var confirm := -1
var origin := Vector2.ZERO
var dragged := false
var message := ""
var smith := preload("res://ui/forge.gd").new()
var fitting := preload("res://ui/fitting.gd").new()
var idle := 0.0
var glow := preload("res://ui/focus_glow.gd").new()
signal closed

func setup(actor: Node) -> void:
	hero = actor
	bag = hero.bag
	add_child(smith)
	smith.hide()
	add_child(fitting)
	fitting.setup(actor)
	hero.progress_changed.connect(queue_redraw)
	for i in bag.BAG:
		rects.append(Rect2(237+(i%6)*40,59+(i/6)*40,38,38))
	for i in 12:
		rects.append(Rect2(23+(i/6)*154,57+i%6*41,38,38))
	for i in 4:
		rects.append(Rect2(261+i*50,280,39,39))
	bag.changed.connect(_sort_grid)
	_sort_grid()
	hide()

func _priority(i: int) -> int:
	var id: String = bag.cells[i]
	if not id:
		return -1000000
	var item = DB.ITEMS[id]
	if item.slot<0:
		return (-3000000 if item.slot==-1 else -2000000)+item.rarity
	# quality already includes each rarity increase at weight 100000.
	return item.rarity*100000+bag.quality(bag.upgrades[i])

func _sort_grid() -> void:
	if not visible:
		return
	order = range(bag.BAG)
	if region:
		for i in bag.BAG:
			var id: String = bag.cells[i]
			if id and DB.region(id)!=region and (DB.region(id) or DB.ITEMS[id].slot>=0):
				rects[i] = Rect2()
				order.erase(i)
	order.sort_custom(func(a,b):
		var delta := _priority(a)-_priority(b)
		return delta>0 if delta else a<b)
	for n in order.size():
		rects[order[n]] = Rect2(237+n%6*40,59+n/6*40,38,38)
	order.append_array(range(bag.BAG,bag.END))
	if selected not in order:
		selected = order[0]
	hover = -1
	confirm = -1
	copy_numbers.clear()
	queue_redraw()

func filter_region() -> void:
	source = -1
	dragged = false
	region = (region+1)%DB.REGIONS.size()
	while region and not bag.cells.slice(0,bag.BAG).any(func(id): return DB.region(id)==region):
		region = (region+1)%DB.REGIONS.size()
	_sort_grid()
	selected = order[0]
	message = ""

func _step(delta: int) -> void:
	selected = order[posmod(order.find(selected)+delta,order.size())]
	confirm = -1
	hover = -1

func _cycle(delta: int) -> void:
	var n: int = bag.stack_size(selected)
	if n<2:
		return
	var id: String = bag.cells[selected]
	var numbers := copy_numbers.duplicate()
	numbers[id] = posmod(numbers.get(id,1)-1+delta,n)+1
	bag.cycle_copy(selected,delta)
	copy_numbers = numbers
	message = ""

func open() -> void:
	region = 0
	smith.hide()
	fitting.hide()
	cursor = Vector2(-1,-1)
	selected = 0
	source = -1
	confirm = -1
	hover = -1
	dragged = false
	message = ""
	show()
	for id in bag.copies:
		bag.best_first(id)
	_sort_grid()
	selected = order[0]
	for index in order:
		if bag.cells[index]:
			selected = index
			break
	queue_redraw()

func cell(point: Vector2) -> int:
	for i in rects.size():
		if rects[i].has_point(point):
			return i
	return -1

func action(i: int) -> void:
	confirm = -1
	message = "" if bag.activate(i) else "Недоступно сейчас"
	queue_redraw()

func dismantle() -> void:
	if not can_break():
		return
	if confirm==selected:
		bag.salvage(selected)
		confirm = -1
		message = "Предмет разобран"
	else:
		confirm = selected
	queue_redraw()

func can_break() -> bool:
	return selected<bag.BAG and bag.cells[selected]!="" and DB.ITEMS[bag.cells[selected]].slot>=0

func equip_best() -> void:
	source = -1
	dragged = false
	confirm = -1
	var result: int = bag.equip_best()
	if result>=bag.BAG:
		selected = result
		message = "Снаряжение обновлено"
	else:
		message = "Уже надето лучшее" if result==0 else "Завершите атаку"
	queue_redraw()

func handle(event: InputEvent) -> void:
	if fitting.visible:
		fitting.handle(event)
		return
	if smith.visible:
		smith.handle(event)
		return
	if event.is_pressed() and not event.is_echo() and ((event is InputEventKey and event.physical_keycode==KEY_B) or (event is InputEventJoypadButton and event.button_index==JOY_BUTTON_RIGHT_SHOULDER)):
		open_forge()
		return
	if event.is_pressed() and not event.is_echo() and ((event is InputEventKey and event.physical_keycode==KEY_V) or (event is InputEventJoypadButton and event.button_index==JOY_BUTTON_LEFT_SHOULDER)):
		open_fitting()
		return
	if event is InputEventJoypadButton and event.pressed:
		hover = -1
		if event.button_index==JOY_BUTTON_A:
			action(selected)
		elif event.button_index==JOY_BUTTON_B:
			closed.emit()
		elif event.button_index==JOY_BUTTON_Y:
			dismantle()
		elif event.button_index==JOY_BUTTON_X:
			bag.retrieve()
		else:
			var steps := {JOY_BUTTON_DPAD_LEFT:-1,JOY_BUTTON_DPAD_RIGHT:1,JOY_BUTTON_DPAD_DOWN:6,JOY_BUTTON_DPAD_UP:-6}
			if event.button_index in [JOY_BUTTON_LEFT_STICK,JOY_BUTTON_RIGHT_STICK]:
				_cycle(-1 if event.button_index==JOY_BUTTON_LEFT_STICK else 1)
			else:
				_step(steps.get(event.button_index,0))
		queue_redraw()
	if event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_G: equip_best()
			KEY_Q: _cycle(-1)
			KEY_L: filter_region()
			KEY_E: _cycle(1)
			KEY_DELETE: dismantle()
			KEY_SPACE: action(selected)
			KEY_3,KEY_4,KEY_5,KEY_6:
				message = "" if bag.move(selected,bag.QUICK+event.physical_keycode-KEY_3) else "Только для зелий"
			KEY_LEFT,KEY_RIGHT,KEY_DOWN,KEY_UP:
				var step := {KEY_LEFT:-1,KEY_RIGHT:1,KEY_DOWN:6,KEY_UP:-6}
				_step(step[event.physical_keycode])
				message = ""
		queue_redraw()
	if event is InputEventMouse:
		cursor = event.position
		hover = cell(cursor)
		if source>=0 and origin.distance_to(cursor)>3:
			dragged = true
		queue_redraw()
	if not event is InputEventMouseButton:
		return
	if event.button_index==MOUSE_BUTTON_RIGHT and event.pressed and hover>=0:
		selected = hover
		action(selected)
	if event.button_index!=MOUSE_BUTTON_LEFT:
		return
	if event.pressed:
		message = ""
		if EXIT.has_point(cursor):
			closed.emit()
		elif SMITH.has_point(cursor):
			open_forge()
		elif REGION.has_point(cursor):
			filter_region()
		elif FIT.has_point(cursor):
			open_fitting()
		elif BEST.has_point(cursor):
			equip_best()
		elif PREVIOUS.has_point(cursor) or NEXT.has_point(cursor):
			_cycle(-1 if PREVIOUS.has_point(cursor) else 1)
		elif USE.has_point(cursor) and bag.cells[selected]:
			action(selected)
		elif BREAK.has_point(cursor):
			dismantle()
		elif FETCH.has_point(cursor) and not bag.reserve.is_empty():
			bag.retrieve()
			message = "" if bag.reserve.is_empty() else "Освободите ячейку"
		elif hover>=0:
			confirm = -1
			selected = hover
			if event.double_click and bag.cells[selected]:
				action(selected)
			elif bag.cells[selected]:
				source = selected
				origin = cursor
				dragged = false
	else:
		if source>=0 and hover>=0 and dragged and source!=hover:
			if bag.move(source,hover):
				selected = hover
			else:
				message = "Слот недоступен"
		source = -1
		dragged = false

func open_forge() -> void:
	source = -1
	dragged = false
	confirm = -1
	if not hero.combat.field.safe:
		message = "Только в убежище"
	else:
		smith.show_item(bag,selected)
	queue_redraw()

func open_fitting() -> void:
	source = -1
	dragged = false
	confirm = -1
	hover = -1
	message = ""
	cursor = Vector2(-1,-1)
	fitting.open(selected)
	queue_redraw()

func _process(dt: float) -> void:
	if not is_visible_in_tree() or smith.visible or fitting.visible:
		return
	glow.update(self,hover if not dragged else -1,dt,hero.combat.field.effects.reduced)
	var last := int(idle)
	idle = fposmod(idle+dt*6,8.0)
	if last!=int(idle):
		queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(0,0,640,360),Color("080614d6"))
	frame(Rect2(9,8,622,344),GOLD)
	frame(Rect2(15,43,208,296))
	frame(Rect2(227,43,255,296))
	frame(Rect2(485,43,140,296))
	label("СНАРЯЖЕНИЕ",20,32,12,GOLD)
	button(shortcut("B")+"   Кузница",SMITH,SMITH.has_point(cursor))
	button(DB.REGIONS[region]+" ›",REGION,REGION.has_point(cursor) or region!=0)
	DB.icon(self,27,Vector2(341,26),22)
	label(str(bag.gold),355,31,12,GOLD)
	if bag.reserve.size():
		button("Запас  ·  %d"%bag.reserve.size(),FETCH,FETCH.has_point(cursor))
	button("×",EXIT,EXIT.has_point(cursor))
	middle(glow.fit(hero.hero_name,12,110),119,68,12,GOLD,112)
	middle("Уровень %d"%hero.level,119,82,10,DIM,112)
	for r in range(48,0,-1):
		draw_circle(Vector2(119,143),r,Color("65b7ff04"))
	draw_arc(Vector2(119,143),44,0,TAU,48,TRIM)
	draw_arc(Vector2(119,143),40,0,TAU,48,Color("54425a"))
	var appearance: Array[String] = []
	for slot in 10:
		appearance.append(hero.outfit(slot))
	var show_back := selected in [bag.BAG+2,bag.BAG+8]
	var model: Texture2D = hero.view.outfit_texture(appearance,int(idle),6 if show_back else 2)
	draw_texture_rect(model,Rect2(55,80,128,128),false)
	var stats := [["Здоровье",hero.vitals.max_health],["Мана",hero.vitals.max_mana],["Силы",hero.vitals.max_stamina],["Броня",hero.bonus("armor")],["Урон",str(hero.bonus("power"))+"%"],["Удача",hero.bonus("luck")]]
	for j in stats.size():
		label(stats[j][0],70,212+j*16,11,DIM)
		label(str(stats[j][1]).trim_suffix(".0"),137,212+j*16,11,CREAM,30,HORIZONTAL_ALIGNMENT_RIGHT)
	middle("Быстрые слоты",355,274,11,GOLD)
	button(shortcut("V")+" Примерка",FIT,FIT.has_point(cursor))
	button("Надеть лучшее",BEST,BEST.has_point(cursor))
	for i in rects.size():
		var rect := rects[i]
		if not rect.has_area():
			continue
		var id: String = bag.cells[i]
		var item = DB.ITEMS.get(id)
		var tint: Color = DB.COLORS[bag.rarity_at(i)] if item else Color("4c4054")
		var hot := i==hover or i==selected
		draw_rect(rect,INK)
		draw_rect(rect.grow(-1),GOLD if hot else tint.darkened(0.35),false)
		draw_rect(rect.grow(-3),Color("332735") if hot else INK.lerp(tint,0.10))
		if item:
			var dim: bool = (dragged and i==source) or (i>=bag.QUICK and not bag.total(id))
			DB.icon(self,item.icon,rect.get_center(),32+glow.lift(i),Color(1,1,1,0.39 if dim else 1.0))
			if i<bag.BAG and DB.region(id):
				gem(rect.end.x-6,rect.position.y+6,3,DB.GEMS[DB.region(id)])
			draw_rect(Rect2(rect.position+Vector2(5,rect.size.y-4),Vector2(rect.size.x-10,2)),tint)
			if bag.is_gear(i) and bag.upgrades[i].plus:
				draw_rect(Rect2(rect.end-Vector2(21,17),Vector2(19,13)),INK)
				label("+%d"%bag.upgrades[i].plus,rect.end.x-21,rect.end.y-7,10,GOLD)
			if bag.stack_size(i)>1:
				var amount := "×%d"%bag.stack_size(i)
				draw_rect(Rect2(rect.position+Vector2(2,2),Vector2(6*amount.length()+3,12)),INK)
				label(amount,rect.position.x+3,rect.position.y+12,10,CREAM)
			if i>=bag.BAG and i<bag.BAG+10 and hero.looks[i-bag.BAG]:
				gem(rect.end.x-6,rect.position.y+6,4,JADE)
			if item.slot<0:
				draw_rect(Rect2(rect.end-Vector2(20,16),Vector2(17,12)),Color("100c19df"))
				label(str(bag.total(id)),rect.end.x-24,rect.end.y-6,10,CREAM,19,HORIZONTAL_ALIGNMENT_RIGHT)
		elif i>=bag.BAG and i<bag.QUICK:
			DB.icon(self,GHOSTS[i-bag.BAG],rect.get_center(),26,Color(0.85,0.77,0.93,0.28))
		if i>=bag.QUICK:
			label(shortcut("bag_3" if i==bag.QUICK else str(i-bag.QUICK+3)),rect.position.x+3,rect.position.y+11,10,GOLD)
		if dragged and source>=0 and source<bag.BAG and i>=bag.BAG and bag.cells[source]:
			var target: int = DB.ITEMS[bag.cells[source]].slot
			if (i>=bag.QUICK and target==-1) or i==bag.BAG+target:
				draw_rect(rect.grow(-2),JADE,false,2)
		if hot:
			for corner in [rect.position,rect.end]:
				gem(corner.x,corner.y,2,GOLD)
	var at := hover if hover>=0 and not dragged and confirm<0 else selected
	details(at)
	if hover>=0 and bag.is_gear(hover) and not dragged and confirm<0:
		compare(hover)
	if BEST.has_point(cursor) and not message:
		middle(shortcut("G")+" · Весь рюкзак",555,328,10,GOLD,130)
	elif message:
		middle(message,555,328,10,JADE if message in ["Снаряжение обновлено","Уже надето лучшее"] else RED,130)
	elif bag.stack_size(at)>1:
		middle(shortcut("Q")+" / "+shortcut("E")+"   Смена копии",555,328,10,DIM,130)
	if dragged and source>=0 and bag.cells[source]:
		DB.icon(self,DB.ITEMS[bag.cells[source]].icon,cursor)

func details(at: int) -> void:
	var item = DB.ITEMS.get(bag.cells[at])
	if not item:
		middle(DB.SLOTS[at-bag.BAG] if at>=bag.BAG and at<bag.QUICK else "Пустая ячейка",555,135,12,GOLD)
		middle("Перетащите сюда",555,159,11,DIM)
		middle("зелье" if at>=bag.QUICK else "предмет",555,175,11,DIM)
		return
	var rank: int = bag.rarity_at(at)
	var tint: Color = DB.COLORS[rank]
	var category: String = DB.SLOTS[item.slot] if item.slot>=0 else ("Зелье" if item.slot==-1 else "Материал")
	if item.icon>=2000 and item.icon<3000:
		var myth := DB.Myths.ICONS.find(item.icon)
		var element: String = DB.Myths.ELEMENT[myth] if myth>=0 else DB.Stock.HOUSES[(item.icon-2000)/30][1]
		category = Forge.ELEMENT[Forge.STONES.find(element) if bag.upgrades[at].enchant<0 else bag.upgrades[at].enchant]
	if at==selected and bag.stack_size(at)>1:
		button("‹",PREVIOUS,PREVIOUS.has_point(cursor))
		button("›",NEXT,NEXT.has_point(cursor))
		middle("Копия %d/%d"%[copy_numbers.get(item.id,1),bag.stack_size(at)],555,69,10,GOLD,78)
	else:
		middle(category,555,62,10,DIM)
	if DB.region(item.id) and not (at==selected and bag.stack_size(at)>1):
		var source_region := DB.region(item.id)
		middle(DB.ORIGINS[source_region],555,74,10,DB.GEMS[source_region],130)
	draw_circle(Vector2(555,104),27,INK)
	draw_arc(Vector2(555,104),28,0,TAU,36,tint)
	DB.icon(self,item.icon,Vector2(555,104),48)
	var text_size := 12
	while text_size>9 and ThemeDB.fallback_font.get_string_size(item.title,0,-1,text_size).x>128:
		text_size -= 1
	middle(item.title,555,150,text_size,CREAM,130)
	var plus: int = bag.upgrades[at].get("plus",0)
	middle(DB.RANKS[rank]+("  +%d"%plus if plus else ""),555,166,11,tint,130)
	var values: Dictionary = bag.bonuses_at(at)
	var y := 181
	for key in values:
		if y>239:
			middle("Ещё  +%d"%(values.size()-5),555,243,9,GOLD,112)
			break
		label(DB.LABELS[key],493,y,10,DIM,102)
		label("%+d"%values[key],587,y,10,JADE if values[key]>0 else RED,30,HORIZONTAL_ALIGNMENT_RIGHT)
		y += 12
	if at!=selected:
		return
	if at>=bag.QUICK:
		button("Убрать",USE,USE.has_point(cursor))
	elif item.slot>=0:
		button("Снять" if at>=bag.BAG else "Надеть",USE,USE.has_point(cursor))
		if can_break():
			button("Подтвердить" if confirm==at else "Разобрать +%d"%(rank+1),BREAK,BREAK.has_point(cursor) or confirm==at)
	elif item.slot==-1:
		button("Выпить",USE,USE.has_point(cursor))
		middle(shortcut("bag_3")+"–"+shortcut("6")+"   ·   Назначить",555,301,11,GOLD,128)
	else:
		middle("В запасе   %d"%bag.total(item.id),555,211,12,GOLD,128)
		middle("Под риском   %d"%bag.unsecured.get(item.id,0),555,230,11,DIM,128)
		if item.icon>=3000:
			var recipe := DB.Stock.refine(item.icon)
			middle("%s ×%d"%[DB.ITEMS[recipe[0]].title,recipe[1]],555,190,10,JADE,126)
			button("Обработать" if hero.combat.field.safe else "В убежище",USE,USE.has_point(cursor))

func compare(index: int) -> void:
	var item = DB.ITEMS[bag.cells[index]]
	var slot: int = bag.BAG+item.slot
	var lines := []
	var values: Dictionary = bag.bonuses_at(index)
	var previous: Dictionary = bag.bonuses_at(slot) if bag.cells[slot] else {}
	if item.style>=0:
		var w: Resource = bag.weapon_at(index)
		var base: Resource = hero.combat.loadout[item.style]
		var before: float = hero.career.weapon_power(base)
		var after: float = hero.career.weapon_power(w)
		lines.append(["Урон   %.1f  →  %.1f"%[before,after],JADE if after>=before else RED])
		var from_crit := roundi(hero.career.crit_chance(base)*100)
		var to_crit := roundi(hero.career.crit_chance(w)*100)
		lines.append(["Крит   %d%%  →  %d%%"%[from_crit,to_crit],JADE if to_crit>=from_crit else RED])
		lines.append(["Дальность   %d  →  %d"%[base.reach,w.reach],JADE if w.reach>=base.reach else RED])
		lines.append([bag.Arsenal.PASSIVES[w.kind],GOLD])
		if item.icon in DB.Myths.ICONS:
			lines.append([DB.Myths.POWERS[DB.Myths.ICONS.find(item.icon)],JADE])
		var state: Dictionary = bag.upgrades[index]
		if state.path>=0:
			lines.append(["Путь • "+Forge.BRANCHES[state.path],JADE])
		if state.rune>=0:
			lines.append(["Руна • "+Forge.RUNES[state.rune],JADE])
		if state.enchant>=0:
			lines.append(["Чары • "+Forge.ELEMENT[state.enchant],JADE])
	else:
		var keys := values.duplicate()
		keys.merge(previous)
		for key in keys:
			var delta: int = values.get(key,0)-previous.get(key,0)
			if index==slot:
				delta = values[key]
			if delta:
				lines.append(["%s   %+d"%[DB.LABELS[key],delta],JADE if delta>0 else RED])
		var group := Forge.group_for(item.id)
		if group:
			var count: int = bag.sets.get(group,0)
			lines.append(["%s   •   %d надето"%[group,count],GOLD])
			for i in 3:
				var n: int = [2,3,5][i]
				lines.append(["%d    %s"%[n,Forge.SET_TEXT[group][i]],JADE if count>=n else DIM])
		if index==slot and hero.looks[item.slot]:
			lines.append(["Облик • "+DB.ITEMS[hero.looks[item.slot]].title,JADE])
	if not lines:
		lines.append(["Без изменения свойств",DIM])
	var x := 250 if index>=bag.BAG else 14
	var title := "Эффекты" if index==slot else "Сравнение с надетым"
	var spacing := 11 if lines.size()>7 else 13
	var padding := 32
	var h := padding+lines.size()*spacing
	var y := 300-h if index<bag.BAG else 179-h/2
	frame(Rect2(x,y,210,h),GOLD)
	middle(title,x+105,y+padding/2+1,12,GOLD,198)
	for i in lines.size():
		label(lines[i][0],x+13,y+padding-1+i*spacing,10 if spacing==11 else 11,lines[i][1],188)
