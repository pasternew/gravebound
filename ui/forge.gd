extends "res://ui/panel.gd"

const Forge = preload("res://items/tempering.gd")
const DB = preload("res://items/catalog.gd")
const Arsenal = preload("res://combat/arsenal.gd")
const BACK := Rect2(512,17,103,30)
const BUY := Rect2(388,287,224,37)
const PREV := Rect2(28,66,33,30)
const NEXT := Rect2(172,66,33,30)
const LEFT := Rect2(386,67,30,30)
const RIGHT := Rect2(585,67,30,30)
var bag
var slots: Array[int] = []
var slot := 0
var op := 0
var choice := 0
var cursor := Vector2.ZERO
var flash := 0.0
var hovering := -1

func show_item(owner_bag,index: int) -> void:
	bag = owner_bag
	slots.clear()
	for i in bag.QUICK:
		if bag.is_gear(i):
			slots.append(i)
	for k in Arsenal.TITLES.size():
		if bag.slot_for(k)>=bag.END:
			slots.append(bag.END+k)
	slot = index if index in slots else bag.slot_for(bag.hero.combat.weapon.kind)
	op = 0
	choice = 0
	flash = 0
	hovering = -1
	show()
	queue_redraw()

func select(direction: int) -> void:
	slot = slots[posmod(slots.find(slot)+direction,slots.size())]
	op = 0
	choice = 0
	flash = 0
	hovering = -1
	queue_redraw()

func count() -> int:
	return 6 if bag.kind_at(slot)>=0 else 4

func options() -> int:
	return [1,10,1,1,5,3][op]

func action(i: int) -> Rect2:
	return Rect2(224,83+i*39,140,34)

func confirm() -> void:
	if bag.craft(slot,op,choice):
		flash = 0.55
	queue_redraw()

func handle(event: InputEvent) -> void:
	if event is InputEventMouse:
		cursor = event.position
		hovering = -1
		for i in count():
			if action(i).has_point(cursor):
				hovering = i
		queue_redraw()
	if event is InputEventMouseButton and event.pressed:
		if event.button_index==MOUSE_BUTTON_RIGHT:
			hide()
		elif event.button_index==MOUSE_BUTTON_WHEEL_UP:
			select(-1)
		elif event.button_index==MOUSE_BUTTON_WHEEL_DOWN:
			select(1)
		elif event.button_index==MOUSE_BUTTON_LEFT:
			if BACK.has_point(cursor):
				hide()
			elif BUY.has_point(cursor):
				confirm()
			elif PREV.has_point(cursor) or NEXT.has_point(cursor):
				select(-1 if PREV.has_point(cursor) else 1)
			elif LEFT.has_point(cursor) or RIGHT.has_point(cursor):
				flash = 0
				choice = posmod(choice+(-1 if LEFT.has_point(cursor) else 1),options())
			elif hovering>=0:
				flash = 0
				op = hovering
				choice = 0
	if not (event is InputEventKey or event is InputEventJoypadButton) or not event.is_pressed() or event.is_echo():
		return
	hovering = -1
	if event is InputEventKey and event.physical_keycode==KEY_B:
		hide()
	elif event.is_action_pressed("ui_accept"):
		confirm()
	elif event.is_action_pressed("ui_up") or event.is_action_pressed("ui_down"):
		flash = 0
		op = posmod(op+(-1 if event.is_action_pressed("ui_up") else 1),count())
		choice = 0
	elif event.is_action_pressed("ui_left") or event.is_action_pressed("ui_right"):
		flash = 0
		choice = posmod(choice+(-1 if event.is_action_pressed("ui_left") else 1),options())
	elif event is InputEventJoypadButton and event.button_index==JOY_BUTTON_B:
		hide()
	elif event is InputEventKey and event.physical_keycode in [KEY_Q,KEY_E]:
		select(-1 if event.physical_keycode==KEY_Q else 1)
	elif event is InputEventJoypadButton and event.button_index in [JOY_BUTTON_LEFT_SHOULDER,JOY_BUTTON_RIGHT_SHOULDER]:
		select(-1 if event.button_index==JOY_BUTTON_LEFT_SHOULDER else 1)
	queue_redraw()

func _process(dt: float) -> void:
	if visible and flash>0:
		flash = maxf(0,flash-dt)
		queue_redraw()

func summary() -> Array:
	var result := []
	var state: Dictionary = bag.upgrades[slot]
	if bag.kind_at(slot)>=0:
		var w: Resource = bag.weapon_at(slot)
		result = ["Урон   %.1f     Крит   %d%%"%[w.damage,roundi(w.critical*100)],"Дальность   %d    Пробой   %d%%"%[w.reach,roundi(w.penetration*100)],"Мастерство   %d / 100"%bag.hero.mastery(w.kind)]
		if state.rune>=0:
			result.append("Руна • "+Forge.RUNES[state.rune])
		if state.path>=0:
			result.append("Путь • "+Forge.BRANCHES[state.path])
	else:
		var v: Dictionary = bag.bonuses_at(slot)
		for key in v:
			result.append("%s   %+d"%[DB.LABELS[key],v[key]])
	if state.enchant>=0:
		result.append("Чары • "+Forge.ELEMENT[state.enchant])
	if state.affix and bag.kind_at(slot)>=0:
		result.append("Ковка • %s %+d"%[DB.LABELS[state.affix],state.roll])
	return result

func effect_text(values: Dictionary) -> String:
	var parts := PackedStringArray()
	for key in values:
		parts.append("%s %+d"%[DB.LABELS[key],values[key]])
	return "   ".join(parts)

func awakening() -> String:
	var item: String = bag.cells[slot]
	return "+10   •   "+effect_text(Forge.AWAKEN.get(item,{}))

func detail(state: Dictionary, weapon: bool) -> Array:
	var plus: int = state.plus
	match op:
		0:
			if plus>=(20 if weapon else 10):
				return ["Предел +%d"%plus,"Максимальная закалка","" if weapon else awakening()]
			if not weapon:
				var gain := "Здоровье +2" + ("    Броня +1" if (plus+1)%5==0 else "")
				return ["+%d   →   +%d"%[plus,plus+1],gain,awakening()]
			var next: int = plus/5
			return ["+%d   →   +%d"%[plus,plus+1],"Урон   +%d%%  →  +%d%%"%[Forge.growth(plus),Forge.growth(plus+1)],Forge.MILESTONES[next]]
		1:
			return [Forge.ELEMENT[choice],Forge.POWERS[choice] if weapon else effect_text(Forge.WEAVE[choice]),"Заменяет предыдущие чары"]
		2:
			var current := "Модификатор отсутствует"
			if state.affix:
				current = "%s   %+d"%[DB.LABELS[state.affix],state.roll]
			return ["Новая грань",current,"Случайная замена свойства"]
		3:
			var rank: int = bag.rarity_at(slot)
			if rank==5:
				return [DB.RANKS[rank],"Высшая редкость","Свойства сохранены"]
			return [DB.RANKS[mini(rank+1,5)],"Урон оружия +2" if weapon else "Урон +1%   Выносливость +2","Свойства сохраняются"]
		4: return [Forge.RUNES[choice],effect_text(Forge.SIGILS[choice]),"Одна ячейка • заменяет руну"]
		5: return [Forge.BRANCHES[choice],effect_text(Forge.EVOLUTIONS[choice]),"Смена пути заменяет бонус"]
	return []

func _draw() -> void:
	if not bag:
		return
	var state: Dictionary = bag.upgrades[slot]
	var rank: int = bag.rarity_at(slot)
	var tint: Color = DB.COLORS[rank]
	var kind: int = bag.kind_at(slot)
	frame(Rect2(7,7,626,346),GOLD)
	frame(Rect2(17,52,198,287))
	frame(Rect2(216,52,156,287))
	frame(Rect2(373,52,250,287))
	label("КУЗНИЦА",26,37,17,GOLD)
	label("Q / E    Смена предмета",164,35,11,DIM)
	DB.icon(self,27,Vector2(385,31),24)
	label(str(bag.gold),402,36,13,GOLD)
	button("К рюкзаку",BACK,BACK.has_point(cursor))
	button("‹",PREV,PREV.has_point(cursor))
	button("›",NEXT,NEXT.has_point(cursor))
	middle("Арсенал" if slot>=bag.END else ("Надето" if slot>=bag.BAG else "Рюкзак"),116,85,12,DIM)
	var rows := summary()
	var dense := rows.size()>8
	var size := 52 if dense else 64
	var center := Vector2(116,132 if dense else 141)
	var ring := 34 if dense else 43
	for radius in [ring,ring-4]:
		draw_arc(center,radius,0,TAU,48,tint.darkened(0.35))
	for i in 20:
		var d := Vector2.from_angle(PI/2+TAU*(i-9.5)/20)
		var done: bool = i<state.plus*(1 if kind>=0 else 2)
		draw_line(center+d*(ring-3),center+d*(ring-1),GOLD if done else tint.darkened(0.6),3 if done else 1)
	for sign_x in [-1,1]:
		gem(116+sign_x*ring,center.y,5,tint)
	if slot>=bag.END:
		Arsenal.icon(self,kind,center,size)
	else:
		DB.icon(self,DB.ITEMS[bag.cells[slot]].icon,center,size)
	if flash>0:
		var t := 1.0-flash/0.55
		for i in 17:
			var delta := Vector2.from_angle(i*TAU/17)
			var pos := center+delta*(22+t*(24+i%5*4))
			draw_line(pos,pos+delta*5,Color(GOLD,1-t),2)
	var title: String = Arsenal.TITLES[kind] if slot>=bag.END else DB.ITEMS[bag.cells[slot]].title
	middle(title+"  +%d"%state.plus,116,182 if dense else 203,12,CREAM,184)
	middle(DB.RANKS[rank],116,198 if dense else 220,11,tint)
	var y := 213 if dense else 238
	for line in rows:
		middle(line,116,y,10,DIM,186)
		y += mini(13,(330-213)/(rows.size()-1)) if dense else 13
	middle("Работа",294,74,13,GOLD)
	for i in count():
		button(Forge.OPS[i],action(i),i==op or i==hovering)
		if i==op:
			draw_line(action(i).position+Vector2(14,29),action(i).end-Vector2(14,5),GOLD)
	var lines := detail(state,kind>=0)
	if options()>1:
		button("‹",LEFT,LEFT.has_point(cursor))
		button("›",RIGHT,RIGHT.has_point(cursor))
	middle(lines[0],500,87,15,GOLD,162)
	middle(lines[1],500,118,11,JADE,230)
	middle(lines[2],500,138,11,DIM,230)
	draw_line(Vector2(394,151),Vector2(600,151),TRIM)
	if (op==0 and state.plus==(20 if kind>=0 else 10)) or (op==3 and rank==5):
		middle("Достигнут предел",500,178,12,GOLD)
		for i in 5:
			gem(456+i*22,196,5,tint)
		if op==0 and kind>=0:
			for j in 4:
				middle(Forge.MILESTONES[j],500,223+j*21,11,JADE,225)
		elif kind<0:
			var group := Forge.group_for(bag.cells[slot])
			if group:
				middle(group,500,223,13,CREAM)
				for j in 3:
					var n: int = [2,3,5][j]
					middle("%d   •   %s"%[n,Forge.SET_TEXT[group][j]],500,245+j*21,11,JADE if bag.sets.get(group,0)>=n else DIM,225)
		else:
			middle(Arsenal.PASSIVES[kind],500,245,12,CREAM,227)
		return
	middle("Материалы",500,171,12,CREAM)
	var bill: Dictionary = bag.cost(slot,op)
	var i := 0
	for key in bill:
		var x := 393+i%2*112
		var row := 193+i/2*27
		var have: int = bag.total(key)
		var enough: bool = have>=bill[key]
		DB.icon(self,DB.ITEMS[key].icon,Vector2(x+9,row),22)
		label("%d / %d"%[have,bill[key]],x+24,row+4,10,JADE if enough else RED,84)
		if Rect2(x-2,row-11,110,23).has_point(cursor):
			draw_rect(Rect2(x+20,row-10,90,20),BASE)
			label(DB.ITEMS[key].title,x+22,row+4,10,GOLD,88)
		i += 1
	var why: String = bag.blocked(slot,op,choice)
	if why:
		middle(why,500,279,11,RED,233)
	elif flash>0:
		middle("Готово",500,279,11,JADE)
	button("Применить",BUY,not why)
