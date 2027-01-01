extends "res://ui/panel.gd"

signal closed
signal chronicles
const HALL := Rect2(205,20,150,33)
signal workshop(station: int)
signal route(destination: int)
const DB = preload("res://items/catalog.gd")
const MAP := 7
const Regions = preload("res://world/regions.gd")
const EXPEDITIONS := Rect2(361,20,211,33)
var preview: Texture2D
const BOARD := 6
const STORE := 5
const EXIT := Rect2(581,23,32,31)
const BUY := Rect2(326,281,265,35)
const UP := Rect2(40,298,48,25)
const DOWN := Rect2(232,298,48,25)
const NAMES := ["Бран","Ива","Мора","Гарт","Северин","Хранилище","Доска заданий","Поселение"]
const ROLES := ["Кузнец","Портная","Алхимик","Оружейник","Коллекционер","Хранилище","Доска заданий","Безмолвный погост","Тренировочный двор","Забытый лес  ·  1–10"]
const GREET := [
	"Слышишь звон? Так поёт лунная руда. Принёс клинок?",
	"Крою и для живых, и для тех, кто вернулся. Что примерим?",
	"У меня три котелка. Из четвёртого лучше не пить.",
	"Проверь хват. Оружие выбирают руками.",
	"У каждой вещи есть память. Даже у осколка кости.",
	"Здесь вещи сохраняют закалку, руны и чары.",
	"После забега вернитесь к доске за золотом и опытом."
]
const DIALOG := [
	[["Откуда у тебя этот молот?","Я выковал его из засова северных ворот. Первым ударом выбил клеймо командира. Вторым поставил своё."],
	["Как укрепить оружие?","Выбери «Кузница». Закалка повышает урон. На +5 появится гнездо для руны. Руду ищи у латников."]],
	[["Зачем на плащах красная нить?","Чтобы узнать своего в тумане. Когда мой брат пропал у ворот, я весь лес обвязала такой нитью."],
	["Можно сменить только облик?","Надень вещь и открой примерочную. Вторая вещь того же типа должна быть с собой. За работу не беру."]],
	[["Что в четвёртом котелке?","Имена. Люди отдают их мне перед походом. Если кто вернётся и забудет своё, даю ему глоток."],
	["Как пить зелья в бою?","Перетащи зелье в быстрый слот рюкзака. Клавиши 3–6 работают даже посреди схватки."]],
	[["Как ты уцелел?","Выбрал длинное копьё и узкую дверь. Под утро у меня осталась только дверь."],
	["Где испытать оружие?","Во дворе за скрещёнными мечами. Чтобы сменить класс, вернись сюда и открой арсенал героя."]],
	[["Что ты ищешь на погосте?","Место на троне пустовало сто лет. Я хочу узнать, кто собрал из костей нового короля."],
	["Что делать с лишней вещью?","Продай её нам за золото или разбери в рюкзаке на звёздную пыль. Выбери нужную копию стрелками."]]
]
var world: Node
var station := 0
var mode := 0
var selected := 0
var first := 0
var rows: Array = []
var tabs: Array = []
var pointer := Vector2(-1,-1)
var result := ""
var confirming := false
var read_only := false
var faces: Texture2D
var glow := preload("res://ui/focus_glow.gd").new()
var clock := 0.0

func _process(dt: float) -> void:
	if not is_visible_in_tree():
		return
	var active := selected
	if station==MAP:
		for i in rows.size():
			if row_rect(i).has_point(pointer) or (mode==0 and _pin(i).distance_to(pointer)<12):
				active = i
		if not world.arena.effects.reduced:
			clock += dt
			queue_redraw()
	else:
		for i in mini(5,rows.size()-first):
			if row_rect(i).has_point(pointer):
				active = first+i
	glow.update(self,active,dt,world.arena.effects.reduced)

func setup(court: Node) -> void:
	world = court
	faces = load("res://art/bazaar.png")
	hide()

func open(place: int, journal := false) -> void:
	station = place
	read_only = journal
	pointer = Vector2(-1,-1)
	tabs = []
	if station<STORE:
		tabs = ["Купить","Продать","Рецепты","Постройка","Разговор"]
		if station in [0,1]:
			tabs.append("Кузница" if station==0 else "Примерка")
	elif station==STORE:
		tabs = ["Забрать","Положить"]
	_switch(0)
	show()

func _switch(next: int) -> void:
	if next==5:
		workshop.emit(station)
		return
	mode = next
	first = 0
	selected = 0
	_refresh()
	_select(0)

func _refresh() -> void:
	if station==MAP:
		rows = ROLES if mode==0 else Regions.NAMES
	elif station==BOARD:
		rows = world.contracts.rows()
	elif mode==4:
		rows = []
		for pair in DIALOG[station]:
			rows.append({"title":pair[0],"description":pair[1],"progress":"","category":"Разговор","reward":"","action":""})
	else:
		rows = world.town.rows(station,mode)
	first = clampi(first,0,maxi(0,rows.size()-5))
	selected = clampi(selected,0,maxi(0,rows.size()-1))
	confirming = false
	queue_redraw()

func _select(index: int) -> void:
	result = ""
	confirming = false
	selected = posmod(index,rows.size()) if rows else 0
	if station==MAP and mode==1:
		preview = preload("res://world/landscape.gd").backdrop(selected)
	if selected<first:
		first = selected
	if selected>=first+5:
		first = selected-4
	queue_redraw()

func _activate() -> void:
	if station==MAP:
		if mode==0:
			route.emit(selected)
		elif world.unlocked(selected):
			route.emit(10+selected)
		else:
			world.arena.sound.play(&"block",0.75)
		return
	if read_only or not rows or not rows[selected].action:
		return
	if rows[selected].get("confirm",false) and not confirming:
		confirming = true
		result = "Подтвердите продажу выбранной вещи"
		queue_redraw()
		return
	result = world.contracts.act(selected) if station==BOARD else world.town.act(station,mode,selected)
	_refresh()

func tab_rect(i: int) -> Rect2:
	var width := 579/tabs.size()
	return Rect2(31+i*width,83,width-3,30)

func row_rect(i: int) -> Rect2:
	if station==MAP:
		if mode==1:
			return Rect2(362,59+43*i,238,41)
		return Rect2(362,57+22*i,242,22)
	return Rect2(34,119+35*i,250,34)

func handle(event: InputEvent) -> void:
	if event is InputEventMouse:
		pointer = event.position
		queue_redraw()
		if not event is InputEventMouseButton or not event.pressed:
			return
		match event.button_index:
			MOUSE_BUTTON_RIGHT: closed.emit()
			MOUSE_BUTTON_WHEEL_UP: _select(selected-1)
			MOUSE_BUTTON_WHEEL_DOWN: _select(selected+1)
			MOUSE_BUTTON_LEFT:
				if event.double_click:
					return
				if EXIT.has_point(pointer):
					closed.emit()
					return
				if station==MAP and mode==0 and HALL.has_point(pointer):
					chronicles.emit()
					return
				if station==MAP and EXPEDITIONS.has_point(pointer):
					_switch(1-mode)
					return
				if BUY.has_point(pointer) and (station!=MAP or pointer.x>=362):
					_activate()
					return
				for i in tabs.size():
					if tab_rect(i).has_point(pointer):
						_switch(i)
						return
				if station==MAP:
					for i in rows.size():
						if row_rect(i).has_point(pointer) or (mode==0 and _pin(i).distance_to(pointer)<12):
							_select(i)
							return
				elif UP.has_point(pointer) or DOWN.has_point(pointer):
					_select(selected+(-1 if UP.has_point(pointer) else 1))
				else:
					for i in mini(5,rows.size()-first):
						if row_rect(i).has_point(pointer):
							_select(i+first)
							return
	elif event.is_pressed() and not event.is_echo() and (event is InputEventKey or event is InputEventJoypadButton):
		pointer = Vector2(-1,-1)
		var key: int = event.physical_keycode if event is InputEventKey else {
			JOY_BUTTON_A:KEY_SPACE,JOY_BUTTON_B:KEY_ESCAPE,JOY_BUTTON_Y:KEY_H,JOY_BUTTON_DPAD_UP:KEY_UP,JOY_BUTTON_DPAD_DOWN:KEY_DOWN,
			JOY_BUTTON_LEFT_SHOULDER:KEY_LEFT,JOY_BUTTON_RIGHT_SHOULDER:KEY_RIGHT
		}.get(event.button_index,0)
		match key:
			KEY_H:
				if station==MAP:
					chronicles.emit()
			KEY_SPACE,KEY_ENTER,KEY_KP_ENTER: _activate()
			KEY_UP,KEY_DOWN: _select(selected+(-1 if key==KEY_UP else 1))
			KEY_LEFT,KEY_RIGHT:
				if station==MAP:
					_switch(1-mode)
				elif tabs:
					_switch(posmod(mode+(-1 if key==KEY_LEFT else 1),tabs.size()))
			KEY_ESCAPE: closed.emit()

func _pin(i: int) -> Vector2:
	var pos: Vector2 = world.destination(i)-Vector2(1024,0)
	return (Vector2(34,55)+pos*0.49).round()

func _map() -> void:
	button("Дальние земли   ›" if mode==0 else "‹   Поселение",EXPEDITIONS,EXPEDITIONS.has_point(pointer))
	if mode==1:
		_atlas()
		return
	label("Карта поселения",37,44,17,GOLD)
	button(shortcut("H")+"   Зал странников",HALL,HALL.has_point(pointer))
	frame(Rect2(30,51,322,273))
	draw_texture_rect(preload("res://art/haven.png"),Rect2(34,55,314,265),false,Color("c4b8c5"))
	var player_pos: Vector2 = (Vector2(34,55)+(world.player.position-Vector2(1024,0))*0.49).round()
	var target := _pin(selected)
	var line := player_pos.direction_to(target)
	var offset := 0 if world.arena.effects.reduced else int(clock*18)%9
	for step in range(7+offset,int(player_pos.distance_to(target))-12,9):
		var dot := (player_pos+line*step).round()
		draw_circle(dot,2,INK)
		draw_circle(dot,1,CREAM)
	for i in ROLES.size():
		var p := _pin(i)
		var r := row_rect(i)
		var hot := i==selected or r.has_point(pointer) or p.distance_to(pointer)<12
		var tint := JADE if hot or i==9 else GOLD
		draw_circle(p,12+glow.lift(i,2),INK)
		draw_arc(p,10,0,TAU,24,tint,2)
		if i==selected:
			draw_arc(p,13,0,TAU,24,JADE)
		middle(str(i+1),p.x,p.y+4,11,tint,20)
		if hot:
			draw_rect(r,Color("433043"))
		label(str(i+1),373,r.position.y+16,11,tint)
		label(ROLES[i],396,r.position.y+16,12,tint if hot or i==9 else CREAM,201)
		if i<STORE:
			label("ур. %d"%world.town.levels[i],564,r.position.y+16,10,DIM)
		if i==BOARD and world.contracts.ready_count():
			gem(582,r.position.y+12,4,JADE)
		if i>=7:
			var visited: bool = world.TERRITORIES[i-6] in world.discovered
			var done: bool = (i==7 and world.cleared) or (i==9 and world.forest_cleared)
			label("Пройдено" if done else ("Открыто" if visited else "Впервые"),550,r.position.y+16,10,JADE if done else DIM)
	draw_circle(player_pos,6,INK)
	gem(player_pos.x,player_pos.y,4,CREAM)
	button("Начать забег" if selected in [7,9] else ("Тренироваться" if selected==8 else "Перейти"),Rect2(362,281,229,35),true)

func _atlas() -> void:
	var c: Color = Regions.COLOR[selected]
	label(Regions.NAMES[selected],36,44,17,c)
	label("Ур. %d"%world.player.level,286,43,12,CREAM)
	frame(Rect2(30,54,322,270),c)
	if preview:
		draw_texture_rect_region(preview,Rect2(34,58,314,139),Rect2(0,0,896,397))
	draw_rect(Rect2(34,172,314,25),Color("120e20df"))
	middle(world.run.Lords.boss_name(selected),191,189,13,c,295)
	var guide: Array = Regions.GUIDE[selected]
	middle(guide[0],191,222,14,GOLD,300)
	middle(guide[1],191,243,12,CREAM,302)
	middle(guide[2],191,260,12,CREAM,302)
	middle("Добыча   ·   "+DB.RANKS[selected+1]+"   ·   "+Regions.MATERIAL[selected],191,296,11,c,303)
	for i in rows.size():
		var r := row_rect(i)
		var open_route: bool = world.unlocked(i)
		var tint: Color = Regions.COLOR[i] if open_route else DIM
		frame(r,tint if selected==i else TRIM,Color("422836") if selected==i or r.has_point(pointer) else INK)
		gem(378,r.position.y+20,5,tint)
		label(rows[i],391,r.position.y+17,12,CREAM if open_route else DIM)
		var status := "Пройдено" if Regions.IDS[i] in world.victories else ("Доступно" if open_route else "Закрыто")
		label(status,391,r.position.y+32,10,tint)
		label(Regions.RANGE[i],526,r.position.y+26,12,tint,63,HORIZONTAL_ALIGNMENT_RIGHT)
	var text := "Начать забег" if world.unlocked(selected) else "Нужен уровень %d"%Regions.LEVEL[selected]
	button(text,Rect2(362,281,229,35),world.unlocked(selected))

func _draw() -> void:
	draw_rect(Rect2(0,0,640,360),Color("090718cf"))
	frame(Rect2(19,14,602,322),GOLD)
	button("×",EXIT,EXIT.has_point(pointer))
	if station==MAP:
		_map()
		return
	var npc := station<STORE
	var src := Rect2(station*96+34,16,28,28) if npc else Rect2(station*96+17,18,62,54)
	frame(Rect2(31,23,57,57))
	draw_texture_rect_region(faces,Rect2(34,26,51,51),src)
	var heading: String = NAMES[station]
	if npc:
		heading += "  ·  "+ROLES[station]+"   /   Ур. %d"%world.town.levels[station]
	if read_only:
		heading = "Журнал заданий"
	label(heading,99,44,15,GOLD,326)
	DB.icon(self,27,Vector2(452,37),22)
	label(str(world.player.bag.gold),469,42,12,GOLD,106)
	label(GREET[station],99,67,11,CREAM,489)
	for i in tabs.size():
		var t := tab_rect(i)
		button(tabs[i],t,i==mode or t.has_point(pointer))
	if station==BOARD:
		middle("Доступно к сдаче   ·   %d"%world.contracts.ready_count(),157,102,12,JADE,248)
		middle("Выберите задание" if not read_only else "Приём и сдача у доски",460,102,12,DIM,272)
	frame(Rect2(295,116,312,207),TRIM,Color("151223"))
	for j in mini(5,rows.size()-first):
		var r := row_rect(j)
		var entry: Dictionary = rows[first+j]
		var item = DB.ITEMS.get(entry.get("id",""))
		var tint: Color = DB.COLORS[entry.get("rarity",item.rarity if item else 0)]
		var active := selected==first+j
		frame(r,GOLD if active else (JADE if r.has_point(pointer) else TRIM),Color("462a36") if active else BASE)
		if item:
			DB.icon(self,item.icon,r.position+Vector2(19,17),24+glow.lift(first+j))
		else:
			gem(53,r.position.y+17,5,JADE if entry.action else GOLD)
		label(entry.title,70,r.position.y+15,11,tint if item else CREAM,209)
		var subtitle: String = entry.progress if station==BOARD else entry.category
		if station==BOARD and entry.action=="Забрать награду":
			gem(271,r.position.y+17,4,JADE)
		label(subtitle,70,r.position.y+27,10,JADE if station==BOARD and entry.action=="Забрать награду" else DIM,209)
	if not rows:
		middle("Здесь пока пусто",160,202,13,DIM,220)
		middle("Выберите другую вкладку",451,193,12,DIM,282)
	else:
		if rows.size()>5:
			button("‹",UP,UP.has_point(pointer))
			button("›",DOWN,DOWN.has_point(pointer))
		middle("%d   /   %d"%[selected+1,rows.size()],160,315,11,DIM)
		var data: Dictionary = rows[selected]
		middle(data.category if mode!=4 else NAMES[station],451,139,11,GOLD,292)
		middle(data.title,451,160,13,CREAM,292)
		draw_multiline_string(ThemeDB.fallback_font,Vector2(310,181),data.description,HORIZONTAL_ALIGNMENT_CENTER,282,11,3,DIM)
		middle(data.progress,451,229,11,CREAM,286)
		middle(data.reward,451,248,12,JADE,290)
		if not read_only and data.action:
			button("Подтвердить" if confirming else data.action,BUY,true)
		elif mode!=4 and not result:
			middle("Посетите доску в поселении" if read_only else data.get("reason",""),451,301,11,GOLD,286)
	if result:
		middle(result,451,269,11,GOLD,286)
