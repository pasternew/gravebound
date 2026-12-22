extends "res://ui/panel.gd"

const BG := preload("res://art/twilight.png")
const Roster = preload("res://progression/roster.gd")
const Dyes = preload("res://actors/dyes.gd")
const Book = preload("res://art/wardrobe.res")
const Sigil = preload("res://ui/sigils.gd")
const Spells = preload("res://combat/spells.gd")
const DB = preload("res://items/catalog.gd")
const NAME := Rect2(256,64,329,34)
const BACK := Rect2(42,292,173,37)
const CREATE := Rect2(389,292,196,37)
const OUTFIT := Rect2(51,235,151,31)
const RANDOM_NAMES := ["Алеста","Ворон","Ильмар","Элира","Сирин","Тихон","Рада","Лис"]
var game: Node
var editor := LineEdit.new()
var creating := false
var slot := 0
var role := 0
var dye := 0
var eyes := 0
var dressed := true
var direction := 2
var focus := 0
var clock := 0.0
var note := ""
var cache := {}
var pointer := Vector2(-1,-1)

func setup(parent: Node) -> void:
	game = parent
	editor.position = NAME.position+Vector2(12,2)
	editor.size = NAME.size-Vector2(24,4)
	editor.max_length = 14
	editor.placeholder_text = "Имя героя"
	editor.add_theme_font_size_override("font_size",15)
	editor.add_theme_color_override("font_color",CREAM)
	editor.add_theme_color_override("caret_color",JADE)
	editor.add_theme_color_override("selection_color",Color("78404a"))
	for key in ["normal","focus","read_only"]:
		editor.add_theme_stylebox_override(key,StyleBoxEmpty.new())
	editor.context_menu_enabled = false
	editor.text_changed.connect(func(_value): note = "")
	add_child(editor)
	hide()

func open(index := -1) -> void:
	game.title.hide()
	game.roster.scan()
	cache.clear()
	note = ""
	pointer = Vector2(-1,-1)
	creating = index>=0
	editor.visible = creating
	show()
	if creating:
		slot = index
		role = 0
		dye = 0
		eyes = 0
		dressed = true
		direction = 2
		focus = 0
		editor.text = RANDOM_NAMES.pick_random()
		editor.grab_focus()
		editor.select_all()
	else:
		editor.release_focus()
		focus = game.roster.slot
	queue_redraw()

func back() -> void:
	editor.release_focus()
	if creating and game.profile.sequence:
		open()
	else:
		hide()
		game.title.open()

func card(i: int) -> Rect2:
	return Rect2(43+i*187,75,179,192)

func option(i: int) -> Rect2:
	match i:
		0: return NAME
		1: return Rect2(256,109,329,40)
		2: return Rect2(256,157,329,30)
		3: return Rect2(256,194,329,35)
		4: return OUTFIT
		5: return Rect2(51,113,151,38)
		6: return CREATE
	return BACK

func _choose(i: int, step := 1) -> void:
	game.world.arena.sound.play(&"menu")
	if not creating:
		if i==3:
			back()
			return
		var data: Dictionary = game.roster.cards[i]
		if data.blocked:
			note = "Файлы недоступны. Выберите другую ячейку."
		elif not data.profile:
			open(i)
		elif game.roster.switch_to(i):
			hide()
			game.title.open()
		return
	if i!=0:
		editor.release_focus()
	match i:
		0:
			editor.grab_focus()
			editor.select_all()
		1: dye = posmod(dye+step,Dyes.NAMES.size())
		2: eyes = posmod(eyes+step,Dyes.EYES.size())
		3: role = posmod(role+step,Roster.ROLES.size())
		4: dressed = not dressed
		5: direction = posmod(direction+step,8)
		6:
			var value := editor.text.strip_edges()
			if not Roster.Profile.valid_name(value):
				note = "Начните с буквы. Допустимы цифры, пробел и дефис."
			elif game.roster.create(slot,value,role,dye,eyes,dressed):
				hide()
				game.play()
			else:
				note = "Запись не удалась. Проверьте ячейку."
		7: back()

func handle(event: InputEvent) -> void:
	if event is InputEventMouse:
		pointer = event.position
		for i in (8 if creating else 4):
			var area := option(i) if creating else (BACK if i==3 else card(i))
			if not area.has_point(pointer):
				continue
			focus = i
			if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT and not event.double_click:
				if creating and i in [1,2]:
					editor.release_focus()
					var col := floori((pointer.x-365)/36)
					if i==1 and col in range(6):
						dye = col
					if i==2 and col in range(4):
						eyes = col
				elif not creating or i!=0:
					_choose(i,-1 if pointer.x<area.get_center().x else 1)
			return
		return
	if not event.is_pressed() or event.is_echo():
		return
	if creating and editor.has_focus():
		if event.is_action_pressed("ui_accept") or event.is_action_pressed("ui_down") or event.is_action_pressed("ui_focus_next"):
			editor.release_focus()
			focus = 1
			get_viewport().set_input_as_handled()
		return
	var dx := int(event.is_action_pressed("ui_right"))-int(event.is_action_pressed("ui_left"))
	var dy := int(event.is_action_pressed("ui_down"))-int(event.is_action_pressed("ui_up"))
	if not creating:
		focus = posmod(focus+dx+dy,4)
	elif dy:
		focus = posmod(focus+dy,8)
	elif dx and focus in [1,2,3,4,5]:
		_choose(focus,dx)
	elif dx and focus>=6:
		focus = 13-focus
	if event.is_action_pressed("ui_accept"):
		_choose(focus)
		get_viewport().set_input_as_handled()

func _process(dt: float) -> void:
	if visible:
		if not game.world.arena.effects.reduced:
			clock += dt
		queue_redraw()

func _portrait(ids: Array, cloth: int, gaze: int, face: int, center: Vector2, scale_px: int) -> void:
	var pose := int(clock*6)%8
	var key := str([ids,cloth,gaze,face,pose])
	if not cache.has(key):
		if cache.size()>=64:
			cache.clear()
		var img: Image = Book.compose(Book.variants(ids),pose,face)
		cache[key] = ImageTexture.create_from_image(Dyes.tint(img,Dyes.palette(cloth,gaze)))
	var size := Vector2.ONE*64*scale_px
	draw_texture_rect(cache[key],Rect2(center-size/2,size),false)

func _dial(at: Vector2, radius: int, tint: Color) -> void:
	draw_circle(at,radius,INK)
	for i in range(radius-4,2,-3):
		draw_circle(at,i,Color(tint,0.023))
	for r in [radius-1,radius-6]:
		draw_arc(at,r,0,TAU,64,TRIM)
	for i in 12:
		var v := Vector2.from_angle(i*TAU/12+clock*0.09)
		var q := at+v*(radius-4)
		gem(q.x,q.y,3 if i%3==0 else 1,tint)

func _slots() -> void:
	for i in 3:
		var r := card(i)
		var x := int(r.get_center().x)
		var data: Dictionary = game.roster.cards[i]
		var state: Dictionary = data.profile
		var tint := JADE if focus==i else GOLD
		frame(r,tint if focus==i else TRIM,Color("282034") if focus==i else BASE)
		middle("I".repeat(i+1),x,99,13,tint)
		_dial(Vector2(x,157),47,tint)
		if state:
			var ids: Array = state.bag.cells.slice(30,40)
			for j in 10:
				if state.get("looks",[]) is Array and state.get("looks",[]).size()==10 and state.looks[j] is String and state.looks[j] in state.bag.cells:
					if state.looks[j]:
						ids[j] = state.looks[j]
			_portrait(ids,state.get("dye",0),state.get("eyes",0),2,Vector2(x,154),2)
			middle(state.get("hero_name","Страж"),x,226,14,CREAM,168)
			middle("Ур. %d   ·   %d зол."%[state.career.level,state.bag.gold],x,246,11,tint,170)
		else:
			if not data.blocked:
				for v in [Vector2.RIGHT,Vector2.DOWN]:
					draw_line(Vector2(x,157)-v*11,Vector2(x,157)+v*11,tint,3)
			middle("Ошибка профиля" if data.blocked else "Создать героя",x,231,13,RED if data.blocked else tint)
	button("Назад",BACK,focus==3)
	middle(note if note else "У каждого героя свои сохранения и склад.",408,315,12,RED if note else DIM,376)

func _draw() -> void:
	draw_texture(BG,Vector2.ZERO)
	draw_rect(Rect2(0,0,640,360),Color("0c09155c"))
	frame(Rect2(23,14,594,333),GOLD,Color("151121f4"))
	for s in [-1,1]:
		draw_line(Vector2(320+s*109,41),Vector2(320+s*260,41),TRIM)
		gem(320+s*109,41,4,GOLD)
	middle("Новый герой" if creating else "Выбор героя",320,47,18,GOLD,204)
	if not creating:
		_slots()
		return
	var tint := Color(Dyes.RAMP[dye][4])
	_dial(Vector2(127,145),76,tint)
	var ids := ["hood","linen","","","pants","shoes","","","pack",""] if dressed else ["","","","","","","","","",""]
	_portrait(ids,dye,eyes,direction,Vector2(127,139),3)
	for s in [-1,1]:
		middle("‹" if s<0 else "›",127+s*84,143,21,JADE if focus==5 else GOLD,22)
	button("Походный наряд" if dressed else "Без экипировки",OUTFIT,focus==4)
	frame(NAME,JADE if editor.has_focus() else (GOLD if focus==0 else TRIM),INK)
	for j in 2:
		var y := 128+j*44
		label("Взгляд" if j else "Ткань",262,y+4,12,CREAM)
		for i in (4 if j else 6):
			var x := 382+36*i
			var selected := (eyes if j else dye)==i
			var col := Color(Dyes.EYES[i][0] if j else Dyes.RAMP[i][3])
			if selected:
				draw_circle(Vector2(x,y),15,JADE if focus==j+1 else GOLD)
			draw_circle(Vector2(x,y),13,INK)
			draw_circle(Vector2(x,y),10,col.darkened(0.35))
			draw_circle(Vector2(x,y-2),8,col)
			gem(x,y,4 if selected else 2,col.lightened(0.7))
	var kind: int = Roster.WEAPONS[role]
	button("‹     "+Roster.ROLES[role]+"     ›",option(3),focus==3)
	Roster.Arsenal.icon(self,kind,Vector2(286,211),27)
	label(Roster.Arsenal.TITLES[kind],260,254,13,tint,144)
	var tip := "Начальный набор можно сменить в поселении."
	for j in 4:
		var id: int = Roster.SPELLS[role][j]
		var point := Vector2(446+j*40,250)
		Sigil.draw(self,id,point)
		if point.distance_to(pointer)<17:
			tip = Spells.BOOK[id][0]+"   ·   "+str(Spells.BOOK[id][3])+" маны"
	middle(note if note else tip,420,282,11,RED if note else DIM,350)
	button("Назад",BACK,focus==7)
	button("Начать игру",CREATE,focus==6)
