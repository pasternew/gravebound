extends "res://ui/panel.gd"

signal closed
signal friends
signal launch(zone: int)
const Book = preload("res://progression/chronicle.gd")
const DB = preload("res://items/catalog.gd")
const REG = preload("res://world/regions.gd")
const TABS := ["Поход","Спутники","Подвиги","Реликвии","Коллекция","Бестиарий"]
const GO := Rect2(329,281,262,34)
const BACK := Rect2(577,21,30,26)
const MORE := Rect2(246,284,49,30)
const LESS := Rect2(43,284,49,30)
var world: Node
var book
var data: Dictionary
var tab := 0
var mode := 1
var zone := 0
var cursor := 0
var note := ""
var rows := []
var hover := Vector2(-1,-1)

func setup(court: Node) -> void:
	world = court
	book = court.chronicle
	hide()

func open() -> void:
	data = book.data
	mode = 1
	zone = 0
	_switch(0)
	show()

func _switch(i: int) -> void:
	if i==1:
		hide()
		friends.emit()
		return
	tab = posmod(i,6)
	match tab:
		0: rows = ["Маршрут","Местность","Сложность"]+Book.RULES
		2: rows = Book.MEDALS
		3: rows = DB.Myths.IDS
		4: rows = data.relics.keys()
		5: rows = data.beasts.keys()
	cursor = 0
	note = ""
	queue_redraw()

func tab_rect(i: int) -> Rect2:
	return Rect2(33+96*i,51,95,29)

func row_rect(i: int) -> Rect2:
	return Rect2(42,94+30*i,254,29)

func _step(n: int) -> void:
	cursor = posmod(cursor+n,maxi(1,rows.size()))
	note = ""
	queue_redraw()

func _change(step: int) -> void:
	if tab!=0:
		_step(step)
		return
	match cursor:
		0: mode = 1+posmod(mode-1+step,3)
		1: zone = posmod(zone+step,5)
		2: data.rank = posmod(data.rank+step,5)
		_: data.rules ^= 1<<(cursor-3)
	note = ""
	world.player.progress_changed.emit()
	queue_redraw()

func _start() -> void:
	if tab==0:
		if not world.unlocked(zone) or (mode==2 and world.player.level<100):
			note = "Нужен уровень %d"%(100 if mode==2 else REG.LEVEL[zone])
		else:
			world.run.delve.requested = mode
			hide()
			launch.emit(10+zone)
	elif tab==2:
		note = "Печати получены" if book.claim(cursor) else "Награда недоступна"
	elif tab==3:
		note = "Вещь получена" if book.buy(cursor) else "Проверьте цену и требования"
	else:
		closed.emit()
	queue_redraw()

func handle(event: InputEvent) -> void:
	if event is InputEventMouse:
		hover = event.position
		queue_redraw()
	if not event.is_pressed() or event.is_echo():
		return
	if event is InputEventMouseButton:
		if event.button_index==MOUSE_BUTTON_WHEEL_UP:
			_step(-1)
		elif event.button_index==MOUSE_BUTTON_WHEEL_DOWN:
			_step(1)
		elif event.button_index==MOUSE_BUTTON_LEFT and not event.double_click:
			if BACK.has_point(hover):
				closed.emit()
			elif GO.has_point(hover):
				_start()
			elif MORE.has_point(hover) or LESS.has_point(hover):
				var step := 1 if MORE.has_point(hover) else -1
				cursor = 6*posmod(cursor/6+step,maxi(1,(rows.size()+5)/6))
				note = ""
			else:
				for i in 6:
					if tab_rect(i).has_point(hover):
						_switch(i)
						return
					if row_rect(i).has_point(hover) and cursor/6*6+i<rows.size():
						cursor = cursor/6*6+i
						note = ""
						if tab==0:
							_change(-1 if hover.x<92 else 1)
						return
	elif event is InputEventKey or event is InputEventJoypadButton:
		var key: int = event.physical_keycode if event is InputEventKey else {
			JOY_BUTTON_A:KEY_ENTER,JOY_BUTTON_B:KEY_ESCAPE,JOY_BUTTON_X:KEY_SPACE,
			JOY_BUTTON_DPAD_UP:KEY_UP,JOY_BUTTON_DPAD_DOWN:KEY_DOWN,
			JOY_BUTTON_DPAD_LEFT:KEY_LEFT,JOY_BUTTON_DPAD_RIGHT:KEY_RIGHT,
			JOY_BUTTON_LEFT_SHOULDER:KEY_Q,JOY_BUTTON_RIGHT_SHOULDER:KEY_E}.get(event.button_index,0)
		match key:
			KEY_LEFT,KEY_RIGHT: _change(-1 if key==KEY_LEFT else 1)
			KEY_UP,KEY_DOWN: _step(-1 if key==KEY_UP else 1)
			KEY_Q,KEY_E: _switch(posmod(tab+(-1 if key==KEY_Q else 1),6))
			KEY_ENTER,KEY_KP_ENTER: _start()
			KEY_SPACE: _change(1)
			KEY_ESCAPE: closed.emit()

func _row(i: int) -> String:
	if tab==0:
		if i<3:
			return [world.run.delve.NAMES[mode],REG.NAMES[zone],Book.LEVELS[data.rank]][i]
		return rows[i]+("   ✓" if data.rules&(1<<(i-3)) else "   –")
	if tab in [3,4]:
		return DB.ITEMS[rows[i]].title
	return rows[i]

func _draw() -> void:
	draw_rect(Rect2(0,0,640,360),Color("080613cd"))
	frame(Rect2(21,13,598,325),GOLD)
	label("Зал странников",38,41,17,GOLD)
	label("Мастерство %d   ·   %d / 2500     ·     Печати %d"%[data.mastery/2500,data.mastery%2500,data.seals],222,39,12,JADE,341,HORIZONTAL_ALIGNMENT_RIGHT)
	button("×",BACK,BACK.has_point(hover))
	for i in 6:
		button(TABS[i],tab_rect(i),tab==i or tab_rect(i).has_point(hover))
	frame(Rect2(35,85,269,239))
	frame(Rect2(312,85,293,239))
	for j in 6:
		var i := cursor/6*6+j
		if i>=rows.size():
			break
		var r := row_rect(j)
		var hot := cursor==i
		if hot or r.has_point(hover):
			frame(r,GOLD if hot else TRIM,Color("422438"))
		if tab in [3,4]:
			DB.icon(self,DB.ITEMS[rows[i]].icon,r.position+Vector2(17,14),24)
		else:
			gem(59,r.position.y+14,4,JADE if hot else GOLD)
		label(_row(i),76,r.position.y+18,11,GOLD if hot else CREAM,212)
	button("‹",LESS,LESS.has_point(hover))
	button("›",MORE,MORE.has_point(hover))
	middle("%d / %d"%[cursor+1 if rows else 0,rows.size()],169,305,12,DIM)
	var action := "Закрыть"
	if tab==0:
		var c: Color = REG.COLOR[zone]
		var texture := preload("res://world/landscape.gd").backdrop(zone)
		draw_texture_rect_region(texture,Rect2(320,92,277,68),Rect2(0,0,896,220))
		middle(world.run.delve.NAMES[mode],458,181,15,c,270)
		middle(["","4 зала, тайный ход и страж","Босс каждые 5 этажей   ·   ур. 100","Победа за 150 секунд"][mode],458,200,11,CREAM,271)
		var count := 0
		for i in 6:
			count += (data.rules>>i)&1
		var payout: float = Book.PAY[data.rank]*(1.0+count*0.12)
		middle("Ур. %s    ·    Здоровье ×%s    ·    Добыча ×%.2f"%[100 if mode==2 else REG.LEVEL[zone],Book.HEALTH[data.rank],payout],458,218,10,GOLD,270)
		middle(rows[cursor]+"   ‹   ›",458,238,11,JADE,265)
		var tip := shortcut("Q")+" / "+shortcut("E")+"   Разделы     ·     ↑ ↓   Выбор"
		if cursor==2:
			tip = "Сложность действует во всех забегах"
		elif cursor>=3:
			tip = "Условий %d / 6    ·    +12%% добычи за каждое"%count
		middle(tip,458,255,10,DIM,266)
		action = "Начать поход"
	elif tab==2:
		DB.icon(self,DB.ITEMS.crown.icon,Vector2(458,136),61)
		middle(rows[cursor],458,189,16,GOLD,267)
		middle(Book.TASKS[cursor],458,211,12,CREAM,265)
		middle("%d / %d"%[book.values()[cursor],Book.LIMITS[cursor]],458,235,12,JADE)
		action = "Получено" if data.medals&(1<<cursor) else "Забрать печати   +%d"%(cursor+2)
	elif tab in [3,4] and rows:
		var item: Resource = DB.ITEMS[rows[cursor]]
		DB.icon(self,item.icon,Vector2(458,131),66)
		middle(item.title,458,186,14,DB.COLORS[item.rarity],268)
		var info := ""
		for key in item.bonuses:
			if info.length()<26:
				info += "%s +%d   "%[DB.LABELS.get(key,key),item.bonuses[key]]
		middle(info,458,209,10,CREAM,270)
		if tab==3:
			middle(["Победите в гонке","Пройдите пятый этаж"][cursor] if cursor<2 else "Комплект   ·   2 / 3 / 5",458,230,11,GOLD,266)
			if cursor<2:
				middle(DB.Myths.POWERS[cursor],458,248,11,JADE,266)
				middle(["Третий удар лечит","Две волны замедляют врагов"][cursor],458,266,10,DIM,266)
			action = "Обменять   ·   %d печатей"%(12 if cursor<2 else 6)
	else:
		DB.icon(self,DB.ITEMS.mask.icon,Vector2(458,135),62)
		middle(rows[cursor] if rows else "Записей пока нет",458,183,14,GOLD,263)
		if rows:
			middle("Побеждено   ·   %d"%data.beasts[rows[cursor]],458,206,12,JADE,267)
		middle("Забеги    %d побед    ·    %d поражений"%[data.wins,data.losses],458,229,11,CREAM,269)
		middle("Башня %d   ·   Рекорд гонки %d с"%[data.depth,data.best],458,248,11,DIM,266)
	if note:
		draw_rect(Rect2(320,255,278,23),BASE)
		middle(note,458,271,11,GOLD,260)
	button(action,GO,GO.has_point(hover))
