extends "res://ui/panel.gd"

const DB = preload("res://items/catalog.gd")
const Forge = preload("res://items/tempering.gd")
const HERO = preload("res://art/warden.png")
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
signal closed

func setup(actor: Node) -> void:
	hero = actor
	bag = hero.bag
	add_child(smith)
	smith.hide()
	for i in bag.BAG:
		rects.append(Rect2(237+(i%6)*40,59+(i/6)*40,38,38))
	for i in 12:
		rects.append(Rect2(23+(i/6)*154,57+i%6*41,38,38))
	for i in 4:
		rects.append(Rect2(261+i*50,280,39,39))
	bag.changed.connect(queue_redraw)
	hide()

func open() -> void:
	smith.hide()
	selected = 0
	source = -1
	confirm = -1
	hover = -1
	dragged = false
	message = ""
	show()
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

func handle(event: InputEvent) -> void:
	if smith.visible:
		smith.handle(event)
		return
	if event.is_pressed() and not event.is_echo() and ((event is InputEventKey and event.physical_keycode==KEY_B) or (event is InputEventJoypadButton and event.button_index==JOY_BUTTON_RIGHT_SHOULDER)):
		open_forge()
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
			selected = posmod(selected+steps.get(event.button_index,0),bag.END)
			confirm = -1
		queue_redraw()
	if event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_DELETE: dismantle()
			KEY_SPACE: action(selected)
			KEY_3,KEY_4,KEY_5,KEY_6:
				message = "" if bag.move(selected,bag.QUICK+event.physical_keycode-KEY_3) else "Только для зелий"
			KEY_LEFT,KEY_RIGHT,KEY_DOWN,KEY_UP:
				var step := {KEY_LEFT:-1,KEY_RIGHT:1,KEY_DOWN:6,KEY_UP:-6}
				selected = posmod(selected+step[event.physical_keycode],bag.END)
				confirm = -1
				hover = -1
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

func _draw() -> void:
	draw_rect(Rect2(0,0,640,360),Color("080614d6"))
	frame(Rect2(9,8,622,344),GOLD)
	frame(Rect2(15,43,208,296))
	frame(Rect2(227,43,255,296))
	frame(Rect2(485,43,140,296))
	label("СНАРЯЖЕНИЕ",20,32,12,GOLD)
	button("B   Кузница",SMITH,SMITH.has_point(cursor))
	label("Рюкзак",249,33,14,CREAM)
	DB.icon(self,27,Vector2(341,26),22)
	label(str(bag.gold),355,31,12,GOLD)
	if bag.reserve.size():
		button("Запас  ·  %d"%bag.reserve.size(),FETCH,FETCH.has_point(cursor))
	button("×",EXIT,EXIT.has_point(cursor))
	middle("Страж  ·  %d"%hero.level,119,76,12,GOLD,112)
	for r in range(48,0,-1):
		draw_circle(Vector2(119,143),r,Color("65b7ff04"))
	draw_arc(Vector2(119,143),44,0,TAU,48,TRIM)
	draw_arc(Vector2(119,143),40,0,TAU,48,Color("54425a"))
	draw_texture_rect_region(HERO,Rect2(87,100,64,84),Rect2(144,11,32,42))
	var stats := [["Здоровье",hero.vitals.max_health],["Мана",hero.vitals.max_mana],["Силы",hero.vitals.max_stamina],["Броня",hero.bonus("armor")],["Урон",str(hero.bonus("power"))+"%"],["Удача",hero.bonus("luck")]]
	for j in stats.size():
		label(stats[j][0],70,212+j*16,11,DIM)
		label(str(stats[j][1]).trim_suffix(".0"),137,212+j*16,11,CREAM,30,HORIZONTAL_ALIGNMENT_RIGHT)
	middle("Быстрые слоты",355,274,11,GOLD)
	middle("ПКМ   ·   Использовать",119,324,11,DIM,196)
	for i in rects.size():
		var rect := rects[i]
		var id: String = bag.cells[i]
		var item = DB.ITEMS.get(id)
		var tint: Color = DB.COLORS[bag.rarity_at(i)] if item else Color("4c4054")
		var hot := i==hover or i==selected
		draw_rect(rect,INK)
		draw_rect(rect.grow(-1),GOLD if hot else tint.darkened(0.35),false)
		draw_rect(rect.grow(-3),Color("332735") if hot else INK.lerp(tint,0.10))
		if item:
			var dim: bool = (dragged and i==source) or (i>=bag.QUICK and not bag.total(id))
			DB.icon(self,item.icon,rect.get_center(),32,Color(1,1,1,0.39 if dim else 1.0))
			draw_rect(Rect2(rect.position+Vector2(5,rect.size.y-4),Vector2(rect.size.x-10,2)),tint)
			if bag.is_gear(i) and bag.upgrades[i].plus:
				draw_rect(Rect2(rect.end-Vector2(21,17),Vector2(19,13)),INK)
				label("+%d"%bag.upgrades[i].plus,rect.end.x-21,rect.end.y-7,10,GOLD)
			if item.slot<0:
				draw_rect(Rect2(rect.end-Vector2(20,16),Vector2(17,12)),Color("100c19df"))
				label(str(bag.total(id)),rect.end.x-24,rect.end.y-6,10,CREAM,19,HORIZONTAL_ALIGNMENT_RIGHT)
		elif i>=bag.BAG and i<bag.QUICK:
			DB.icon(self,GHOSTS[i-bag.BAG],rect.get_center(),26,Color(0.85,0.77,0.93,0.28))
		if i>=bag.QUICK:
			label(str(i-bag.QUICK+3),rect.position.x+3,rect.position.y+11,10,GOLD)
		if hot:
			for corner in [rect.position,rect.end]:
				gem(corner.x,corner.y,2,GOLD)
	var at := hover if hover>=0 and not dragged and confirm<0 else selected
	details(at)
	if hover>=0 and bag.is_gear(hover) and not dragged and confirm<0:
		compare(hover)
	if message:
		middle(message,555,328,10,RED,130)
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
	middle(category,555,67,11,DIM)
	draw_circle(Vector2(555,104),27,INK)
	draw_arc(Vector2(555,104),28,0,TAU,36,tint)
	DB.icon(self,item.icon,Vector2(555,104),48)
	var text_size := 12
	while text_size>9 and ThemeDB.fallback_font.get_string_size(item.title,0,-1,text_size).x>128:
		text_size -= 1
	middle(item.title,555,150,text_size,CREAM,130)
	middle(DB.RANKS[rank],555,166,11,tint,130)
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
		middle("3–6   ·   Назначить",555,301,11,GOLD,128)
	else:
		middle("В запасе   %d"%bag.total(item.id),555,211,12,GOLD,128)
		middle("Под риском   %d"%bag.unsecured.get(item.id,0),555,230,11,DIM,128)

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
	var x := 14 if index<bag.BAG else 235
	var title := "Эффекты" if index==slot else "Сравнение с надетым"
	var h := 42+lines.size()*14
	var y := 179-h/2
	frame(Rect2(x,y,210,h),GOLD)
	middle(title,x+105,y+22,12,GOLD,198)
	for i in lines.size():
		label(lines[i][0],x+13,y+41+i*14,11,lines[i][1],188)
