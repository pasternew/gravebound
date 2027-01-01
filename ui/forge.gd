extends "res://ui/progression_art.gd"

const Forge = preload("res://items/tempering.gd")
const DB = preload("res://items/catalog.gd")
const Arsenal = preload("res://combat/arsenal.gd")
const SOURCES := {
	"ore":"Лунная руда • латники",
	"gold":"Золото • враги и сундуки",
	"bone":"Костяной осколок • обычные враги",
	"shard":"Кристалл ночи • элита и босс",
	"relic":"Осколок трона • Король костей",
	"soul":"Душа врага • элитные враги",
	"dust":"Звёздная пыль • разбор снаряжения"
}
const SERVICE := ["Закалить","Зачаровать","Перековать","Поднять редкость","Вставить руну","Выбрать путь"]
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
var glow := preload("res://ui/focus_glow.gd").new()
var feedback := ""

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
		var updated: Dictionary = bag.upgrades[slot]
		match op:
			0: feedback = "Закалка  +%d"%updated.plus
			1: feedback = "Чары • "+Forge.ELEMENT[updated.enchant]
			2: feedback = "Ковка • %s %+d"%[DB.LABELS[updated.affix],updated.roll]
			3: feedback = DB.RANKS[bag.rarity_at(slot)]
			4: feedback = "Руна • "+Forge.RUNES[updated.rune]
			5: feedback = "Путь • "+Forge.BRANCHES[updated.path]
		flash = 1.15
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
	if not is_visible_in_tree() or not bag:
		return
	glow.update(self,hovering if hovering>=0 else op,dt,bag.hero.combat.field.effects.reduced)
	if flash>0:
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
	return "+10   •   "+effect_text(Forge.AWAKEN.get(DB.Regalia.base(item),{}))

func preview_gain(state: Dictionary, weapon: bool) -> String:
	var next := state.duplicate()
	if op==0:
		next.plus += 1
	else:
		next.rise += 1
	var gear = DB.ITEMS[bag.cells[slot]] if slot<bag.END else null
	if weapon:
		var before: Resource = bag.weapon_at(slot)
		var after := Forge.imbue(Arsenal.make(before.kind),gear,next)
		return "Урон оружия   %.1f  →  %.1f"%[before.damage,after.damage]
	var old: Dictionary = bag.bonuses_at(slot)
	var new := Forge.bonuses(gear,next,false)
	if op==3:
		return "Урон +1%   Выносливость +2"
	var line := "ОЗ  %+d → %+d"%[old.get("hp",0),new.hp]
	if next.plus%5==0:
		line += "     Броня  %d → %d"%[old.get("armor",0),new.armor]
	return line

func detail(state: Dictionary, weapon: bool) -> Array:
	var plus: int = state.plus
	match op:
		0:
			if plus>=(20 if weapon else 10):
				return ["Предел +%d"%plus,"Максимальная закалка","" if weapon else awakening()]
			return ["Закалка  +%d → +%d"%[plus,plus+1],preview_gain(state,weapon),Forge.MILESTONES[plus/5] if weapon else awakening()]
		1:
			return [Forge.ELEMENT[choice],Forge.POWERS[choice] if weapon else effect_text(Forge.WEAVE[choice]),"Заменит чары «%s»"%Forge.ELEMENT[state.enchant] if state.enchant>=0 else "Добавит эффект к предмету"]
		2:
			var current := "Модификатор отсутствует"
			if state.affix:
				current = "%s   %+d"%[DB.LABELS[state.affix],state.roll]
			return ["Случайный бонус",current,"Заменит этот бонус случайным" if state.affix else "Добавит случайное свойство"]
		3:
			var rank: int = bag.rarity_at(slot)
			if rank==5:
				return [DB.RANKS[rank],"Высшая редкость","Свойства сохранены"]
			return [DB.RANKS[rank+1],preview_gain(state,weapon),"Свойства сохраняются"]
		4: return [Forge.RUNES[choice],effect_text(Forge.SIGILS[choice]),"Одна ячейка • заменяет руну"]
		5: return [Forge.BRANCHES[choice],effect_text(Forge.EVOLUTIONS[choice]),["Особый • разлом брони","Особый • лезвие на орбите","Особый • кровавый круг"][choice]]
	return []

func _furnace(center: Vector2,radius: int) -> void:
	var y := int(center.y+radius)
	var fire := Color("f48a41")
	for i in 10:
		draw_rect(Rect2(27,y-68+i*6,178,6),INK.lerp(fire,0.025+i*i*0.006))
	for side in [-1,1]:
		var edge: int = 116+side*88
		for i in 10:
			var x: int = 116+side*(41+i*5)
			var h := 9+i*i/2+(i*3)%8
			draw_rect(Rect2(x-3,y-h,6,h),INK)
			draw_rect(Rect2(x-2,y-h,4,1),BRASS)
			if i%2:
				draw_rect(Rect2(x-1,y-h+4,2,5),OXIDE)
		for i in 3:
			var x: int = edge-side*(11+i*11)
			var h := 14+i*5
			draw_rect(Rect2(x-3,y-h,7,h),BRASS)
			draw_rect(Rect2(x-3,y-h,3,h),OXIDE)
			draw_rect(Rect2(x-3,y-h,7,2),GOLD)
			draw_rect(Rect2(x-1,y-h-4,2,4),INK)
			draw_circle(Vector2(x,y-h-6),7,Color(fire,0.16))
			gem(x,y-h-6,4,fire)
			draw_rect(Rect2(x,y-h-13,1,8),CREAM)
	draw_rect(Rect2(27,y-8,178,9),INK)
	draw_rect(Rect2(27,y-4,178,1),TRIM)
	draw_circle(center,radius+3,INK)
	draw_circle(center,radius-4,Color("311925"))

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
	label(shortcut("Q")+" / "+shortcut("E")+"   Сменить предмет",152,27,11,CREAM)
	label("Улучшения сохраняются после забега",152,43,10,DIM)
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
	_furnace(center,ring)
	var t := clampf((1.15-flash)/0.55,0,1)
	var animate: bool = t<1 and not bag.hero.combat.field.effects.reduced
	if animate:
		draw_circle(center,ring-3,Color(GOLD,0.26*(1-t)))
		size += roundi(sin(t*PI)*8)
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
	if animate:
		for i in 17:
			var delta := Vector2.from_angle(i*TAU/17)
			var pos := center+delta*(17+t*(ring-10+i%5*3))
			draw_line(pos,pos+delta*5,Color(GOLD,1-t),2)
		draw_arc(center,ring+6*(1-t),0,TAU,48,Color(CREAM,1-t),2)
	var title: String = Arsenal.TITLES[kind] if slot>=bag.END else DB.ITEMS[bag.cells[slot]].title
	middle(title+"  +%d"%state.plus,116,182 if dense else 203,12,CREAM,184)
	middle(DB.RANKS[rank],116,198 if dense else 220,11,tint)
	var y := 213 if dense else 238
	for line in rows:
		middle(line,116,y,10,DIM,186)
		y += mini(13,(330-213)/(rows.size()-1)) if dense else 13
	middle("Улучшения",294,74,13,GOLD)
	for i in count():
		button(SERVICE[i],action(i),i==op or i==hovering)
		if i==glow.index:
			var line := action(i)
			draw_line(line.position+Vector2(14,29),line.position+Vector2(14+glow.lift(i,112),29),GOLD)
	var lines := detail(state,kind>=0)
	if options()>1:
		button("‹",LEFT,LEFT.has_point(cursor))
		button("›",RIGHT,RIGHT.has_point(cursor))
	middle(lines[0],500,87,15,GOLD,162)
	middle(lines[1],500,118,11,JADE,230)
	middle(lines[2],500,138,11,DIM,230)
	filigree(498,151,103)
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
	label("Стоимость",391,169,11,GOLD)
	label("Есть / нужно",503,169,11,CREAM,102,HORIZONTAL_ALIGNMENT_RIGHT)
	var bill: Dictionary = bag.cost(slot,op)
	var i := 0
	var hint := ""
	var missing := ""
	for key in bill:
		var row := 182+i*17
		var have: int = bag.total(key)
		var enough: bool = have>=bill[key]
		if not enough and not missing:
			missing = SOURCES[key]
		if Rect2(385,row-8,225,17).has_point(cursor):
			hint = SOURCES[key]
			draw_rect(Rect2(385,row-8,225,17),Color("372636"))
		DB.icon(self,DB.ITEMS[key].icon,Vector2(397,row),16)
		label(DB.ITEMS[key].title,412,row+4,10,CREAM,109)
		label("%d / %d"%[have,bill[key]],520,row+4,10,JADE if enough else RED,85,HORIZONTAL_ALIGNMENT_RIGHT)
		i += 1
	var why: String = bag.blocked(slot,op,choice)
	if hint:
		middle(hint,500,279,11,GOLD,233)
	elif flash>0:
		middle(feedback,500,279,11,JADE,233)
	elif why=="Не хватает ресурсов":
		middle(missing,500,279,11,RED,233)
	elif why:
		middle(why,500,279,11,RED,233)
	else:
		middle("Наведите на материал для подсказки",500,279,10,DIM,233)
	button("Не хватает ресурсов" if why=="Не хватает ресурсов" else SERVICE[op]+"  ·  %d зол."%bill.gold,BUY,not why)
