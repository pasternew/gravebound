extends "res://ui/panel.gd"

const DB = preload("res://items/catalog.gd")
const Pose = preload("res://actors/poses.gd")
const BACK := Rect2(504,16,112,29)
const APPLY := Rect2(427,264,180,31)
const RESET := Rect2(427,300,180,29)
const PLAY := Rect2(134,296,160,32)
const PREV_FRAME := Rect2(32,296,93,32)
const NEXT_FRAME := Rect2(303,296,88,32)
const PREV_DIRECTION := Rect2(32,256,33,32)
const NEXT_DIRECTION := Rect2(169,256,33,32)
const PREV_POSE := Rect2(221,256,33,32)
const NEXT_POSE := Rect2(358,256,33,32)
const PREV_LOOK := Rect2(423,179,26,34)
const NEXT_LOOK := Rect2(585,179,26,34)
const ANGLES := ["Вправо","Вправо вниз","Спереди","Влево вниз","Влево","Влево вверх","Со спины","Вправо вверх"]
const POSES := ["Покой","Шаг","Бег","Перекат","Взмах","Выстрел","Заклинание","Блок"]
const ROWS := Pose.START + [38,50,62,74]
const LENGTHS := Pose.COUNTS + [12,12,12,8]
const SPEEDS := [6,9,13,16,14,14,14,8]

var hero: Node
var slot := 0
var direction := 2
var pose := 0
var choice := 0
var ids: Array[String] = []
var owned: Array[String] = []
var cursor := Vector2(-1,-1)
var playing := true
var tick := 0.0
var feedback := ""
var glow := preload("res://ui/focus_glow.gd").new()

func setup(actor: Node) -> void:
	hero = actor
	hide()

func open(index: int) -> void:
	var bag = hero.bag
	var id: String = bag.cells[index]
	var item = DB.ITEMS.get(id)
	var initial: int = index-bag.BAG if index>=bag.BAG and index<bag.BAG+10 else 0
	if item and item.slot in range(10):
		initial = item.slot
	else:
		id = ""
	cursor = Vector2(-1,-1)
	playing = true
	pose = 0
	tick = 0.0
	select_slot(initial,id)
	show()

func select_slot(index: int, preferred := "") -> void:
	slot = posmod(index,10)
	owned = hero.available_looks(slot)
	ids = owned.duplicate()
	for item in DB.ITEMS.values():
		if item.slot==slot and item.id not in ids:
			ids.append(item.id)
	direction = 6 if slot in [2,8] else 2
	choice = maxi(0,ids.find(preferred if preferred else hero.outfit(slot)))
	feedback = ""
	queue_redraw()

func candidate() -> String:
	return ids[choice] if not ids.is_empty() else ""

func _pick(index: int) -> void:
	if ids.is_empty():
		return
	choice = posmod(index,ids.size())
	feedback = ""
	queue_redraw()

func _change_pose(step: int) -> void:
	pose = posmod(pose+step,POSES.size())
	tick = 0
	queue_redraw()

func _turn(step: int) -> void:
	direction = posmod(direction+step,Pose.DIRECTIONS)
	queue_redraw()

func _advance(step: int) -> void:
	playing = false
	tick = posmod(int(tick)+step,LENGTHS[pose])
	queue_redraw()

func _restricted(clear: bool) -> String:
	if not clear and candidate() not in owned:
		return "Нет в рюкзаке"
	if not hero.combat.field.safe:
		return "Только в убежище"
	if not hero.bag.cells[hero.bag.BAG+slot]:
		return "Наденьте вещь в этот слот"
	if clear and not hero.looks[slot]:
		return "Исходный вид"
	if not clear and candidate()==hero.outfit(slot):
		return "Текущий облик"
	return ""

func _commit(clear: bool) -> void:
	if _restricted(clear):
		return
	var next := "" if clear or candidate()==hero.bag.cells[hero.bag.BAG+slot] else candidate()
	if hero.change_look(slot,next):
		choice = maxi(0,ids.find(hero.outfit(slot)))
		hero.combat.field.sound.play(&"gate",1.3)
		feedback = "Облик применён" if next else "Исходный вид"
	else:
		feedback = "Смена недоступна"
	queue_redraw()

func _category(i: int) -> Rect2:
	return Rect2(423+i%5*38,58+i/5*38,36,36)

func _option(i: int) -> Rect2:
	return Rect2(517+43*(i-0.5*mini(2,ids.size()-1))-20,175,40,42)

func _first() -> int:
	return clampi(choice-1,0,maxi(0,ids.size()-3))

func _click() -> void:
	if BACK.has_point(cursor):
		hide()
	elif PREV_DIRECTION.has_point(cursor):
		_turn(-1)
	elif NEXT_DIRECTION.has_point(cursor):
		_turn(1)
	elif PREV_POSE.has_point(cursor):
		_change_pose(-1)
	elif NEXT_POSE.has_point(cursor):
		_change_pose(1)
	elif PREV_LOOK.has_point(cursor):
		_pick(choice-1)
	elif NEXT_LOOK.has_point(cursor):
		_pick(choice+1)
	elif PLAY.has_point(cursor):
		playing = not playing
	elif not playing and PREV_FRAME.has_point(cursor):
		_advance(-1)
	elif not playing and NEXT_FRAME.has_point(cursor):
		_advance(1)
	elif APPLY.has_point(cursor):
		_commit(false)
	elif RESET.has_point(cursor):
		_commit(true)
	else:
		for i in 10:
			if _category(i).has_point(cursor):
				select_slot(i)
				return
		for i in mini(3,ids.size()):
			if _option(i).has_point(cursor):
				_pick(_first()+i)
				return

func handle(event: InputEvent) -> void:
	if event is InputEventMouse:
		cursor = event.position
		if event is InputEventMouseButton and event.pressed:
			match event.button_index:
				MOUSE_BUTTON_LEFT: _click()
				MOUSE_BUTTON_RIGHT: hide()
				MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN:
					var step := 1 if event.button_index==MOUSE_BUTTON_WHEEL_DOWN else -1
					if cursor.x>=411:
						_pick(choice+step)
					elif cursor.x<211:
						_turn(step)
					else:
						_change_pose(step)
	elif event.is_pressed() and not event.is_echo() and (event is InputEventKey or event is InputEventJoypadButton):
		cursor = Vector2(-1,-1)
		var key: int = event.physical_keycode if event is InputEventKey else {
			JOY_BUTTON_A:KEY_ENTER,JOY_BUTTON_B:KEY_V,JOY_BUTTON_Y:KEY_R,JOY_BUTTON_X:KEY_SPACE,
			JOY_BUTTON_LEFT_SHOULDER:KEY_Q,JOY_BUTTON_RIGHT_SHOULDER:KEY_E,
			JOY_BUTTON_DPAD_LEFT:KEY_LEFT,JOY_BUTTON_DPAD_RIGHT:KEY_RIGHT,
			JOY_BUTTON_DPAD_UP:KEY_UP,JOY_BUTTON_DPAD_DOWN:KEY_DOWN,
			JOY_BUTTON_LEFT_STICK:KEY_A,JOY_BUTTON_RIGHT_STICK:KEY_D
		}.get(event.button_index,0)
		match key:
			KEY_V: hide()
			KEY_Q: _turn(-1)
			KEY_E: _turn(1)
			KEY_A: _change_pose(-1)
			KEY_D: _change_pose(1)
			KEY_UP: select_slot(slot-1)
			KEY_DOWN: select_slot(slot+1)
			KEY_LEFT: _pick(choice-1)
			KEY_RIGHT: _pick(choice+1)
			KEY_ENTER,KEY_KP_ENTER: _commit(false)
			KEY_R: _commit(true)
			KEY_SPACE: playing = not playing
			KEY_COMMA: _advance(-1)
			KEY_PERIOD: _advance(1)
	queue_redraw()

func _process(dt: float) -> void:
	if not is_visible_in_tree():
		return
	var active := choice
	for i in mini(3,ids.size()):
		if _option(i).has_point(cursor):
			active = _first()+i
	glow.update(self,active,dt,hero.combat.field.effects.reduced)
	if not playing:
		return
	var before := int(tick)
	tick = fposmod(tick+dt*SPEEDS[pose],LENGTHS[pose])
	if before!=int(tick):
		queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(0,0,640,360),INK)
	frame(Rect2(9,8,622,344),GOLD)
	frame(Rect2(16,49,390,291),TRIM,Color("141225"))
	frame(Rect2(410,49,213,291),TRIM,Color("19152a"))
	label("ПРИМЕРОЧНАЯ",26,35,15,GOLD)
	middle("Для смены нужна вещь в рюкзаке",324,35,12,DIM,310)
	button(shortcut("V")+"   К рюкзаку",BACK,BACK.has_point(cursor))
	var worn: Array[String] = []
	for i in 10:
		worn.append(hero.outfit(i))
	var preview := worn.duplicate()
	if candidate():
		preview[slot] = candidate()
	_stage(117,worn,"Сейчас",Color("b8a6e2"))
	_stage(306,preview,"Примерка",JADE)
	draw_line(Vector2(211,72),Vector2(211,237),TRIM)
	for y in [72,237]:
		gem(211,y,4,GOLD)
	_stepper(PREV_DIRECTION,NEXT_DIRECTION,ANGLES[direction])
	_stepper(PREV_POSE,NEXT_POSE,POSES[pose])
	if playing:
		middle(shortcut("Q")+" / "+shortcut("E"),78,317,11,DIM,88)
		middle(shortcut("A")+" / "+shortcut("D"),349,317,11,DIM,88)
		button("Пауза",PLAY,PLAY.has_point(cursor))
	else:
		button("‹  Кадр",PREV_FRAME,PREV_FRAME.has_point(cursor))
		button("Кадр  ›",NEXT_FRAME,NEXT_FRAME.has_point(cursor))
		button("Играть    %02d / %02d"%[int(tick)+1,LENGTHS[pose]],PLAY,PLAY.has_point(cursor))
	_draw_looks(worn)

func _stage(x: int, parts: Array[String], title: String, hue: Color) -> void:
	middle(title,x,74,13,hue)
	var center := Vector2(x,156)
	for i in 12:
		draw_circle(center,75-i*5,Color(hue,0.015))
	for i in 7:
		var a := PI*i/3.5
		draw_arc(center,68,a+0.07,a+0.82,18,Color(hue,0.22))
		var p := center+Vector2.from_angle(a)*68
		gem(roundi(p.x),roundi(p.y),2,hue)
	draw_arc(center,64,0,TAU,48,Color(hue,0.1))
	draw_set_transform(Vector2(x,219),0,Vector2(1,0.25))
	draw_circle(Vector2.ZERO,62,Color("0d0a17"))
	for radius in [51,58]:
		draw_arc(Vector2.ZERO,radius,0,TAU,36,Color(hue,0.67),2)
	draw_set_transform(Vector2.ZERO)
	var armed := pose>=4
	var row: int = ROWS[pose]+int(tick)-(38 if armed else 0)
	var tex: Texture2D = hero.view.outfit_texture(parts,row,direction,armed)
	draw_texture_rect(tex,Rect2(x-96,68 if armed else 63,192,192),false)

func _stepper(prev: Rect2,next: Rect2,text: String) -> void:
	button("‹",prev,prev.has_point(cursor))
	button("›",next,next.has_point(cursor))
	middle(text,(prev.end.x+next.position.x)/2,prev.position.y+21,12,CREAM,102)

func _draw_looks(worn: Array[String]) -> void:
	var hover := -1
	for i in 10:
		var r := _category(i)
		if r.has_point(cursor):
			hover = i
		var active := i==slot
		frame(r,GOLD if active else (JADE if hover==i else TRIM.darkened(0.35)),Color("503040") if active else INK)
		var item = DB.ITEMS.get(worn[i])
		DB.icon(self,item.icon if item else i,r.get_center(),29,Color.WHITE if item else Color("ffffff66"))
		if hero.looks[i]:
			gem(r.end.x-4,r.position.y+4,3,JADE)
	middle(DB.SLOTS[slot],517,153,13,GOLD,180)
	for side in [-1,1]:
		draw_line(Vector2(517+side*52,148),Vector2(517+side*86,148),TRIM)
		gem(517+side*52,148,3,GOLD)
	var item_hover := ""
	if ids.size()>1:
		button("‹",PREV_LOOK,PREV_LOOK.has_point(cursor))
		button("›",NEXT_LOOK,NEXT_LOOK.has_point(cursor))
	for i in mini(3,ids.size()):
		var j := _first()+i
		var item = DB.ITEMS[ids[j]]
		var r := _option(i)
		if r.has_point(cursor) and j!=choice:
			item_hover = item.title
		frame(r,JADE if choice==j else DB.COLORS[item.rarity],Color("1a3e42") if choice==j else INK)
		DB.icon(self,item.icon,r.get_center(),32+glow.lift(j),Color.WHITE if ids[j] in owned else Color("ffffff99"))
		if ids[j] not in owned:
			_lock(r.end-Vector2(7,8))
		if ids[j]==worn[slot]:
			gem(r.get_center().x,r.end.y-2,3,JADE)
	var current = DB.ITEMS.get(candidate())
	if current:
		middle(current.title,517,236,12,DB.COLORS[current.rarity],191)
	else:
		middle("Пока нет обликов",517,201,12,DIM,186)
	var status := "В наличии   %d / %d"%[owned.size(),ids.size()]
	if current and DB.region(current.id):
		var source: String = DB.REGIONS[DB.region(current.id)]
		status = "%s   ·   %d / %d   ·   Есть %d"%[source,choice+1,ids.size(),owned.size()]
	if hover>=0 and hover!=slot:
		status = DB.SLOTS[hover]
	elif item_hover:
		status = item_hover
	elif feedback:
		status = feedback
	middle(status,517,253,10,DIM,186)
	var reason := _restricted(false)
	if not reason:
		button("Применить облик",APPLY,APPLY.has_point(cursor))
	else:
		middle(reason,517,284,12,JADE if current and candidate()==worn[slot] else DIM,184)
	if not _restricted(true):
		button(shortcut("fit_R")+"   Вернуть исходный",RESET,RESET.has_point(cursor))
	else:
		middle("Без изменения свойств",517,319,11,DIM,180)

func _lock(p: Vector2) -> void:
	draw_circle(p,7,INK)
	draw_arc(p+Vector2.UP,3,PI,TAU,8,GOLD)
	draw_rect(Rect2(p-Vector2(4,1),Vector2(9,6)),GOLD)
	draw_line(p,p+Vector2.DOWN*2,INK)
