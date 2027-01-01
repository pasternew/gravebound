extends "res://ui/panel.gd"

signal closed
const Ally = preload("res://actors/companion.gd")
const EXIT := Rect2(552,32,36,29)
const APPLY := Rect2(355,271,211,35)
const REST := Rect2(68,271,248,35)
var pet: Node
var selected := 0
var branch := 0
var pointer := Vector2(-1,-1)

func setup(world: Node) -> void:
	pet = world.friend
	hide()

func open() -> void:
	pointer = Vector2(-1,-1)
	_select(maxi(pet.active,0))
	show()

func _select(i: int) -> void:
	selected = posmod(i,Ally.PACK.size())
	branch = pet.paths[selected]
	queue_redraw()

func tile(i: int) -> Rect2:
	return Rect2(65+i%5*51,81+i/5*45,49,43)

func path_box(i: int) -> Rect2:
	return Rect2(352+111*i,199,106,28)

func _apply(slot: int) -> void:
	if pet.recruit(slot,branch):
		pet.court.arena.sound.play(&"menu")
		closed.emit()

func handle(event: InputEvent) -> void:
	if event is InputEventMouse:
		pointer = event.position
		queue_redraw()
		if not event is InputEventMouseButton or not event.pressed:
			return
		if event.button_index==MOUSE_BUTTON_RIGHT or EXIT.has_point(pointer):
			closed.emit()
			return
		if event.button_index!=MOUSE_BUTTON_LEFT:
			return
		for i in Ally.PACK.size():
			if tile(i).has_point(pointer):
				_select(i)
				return
		if APPLY.has_point(pointer):
			_apply(selected)
		elif REST.has_point(pointer):
			_apply(-1)
		elif pet.level(selected)>=3:
			for i in 2:
				if path_box(i).has_point(pointer):
					branch = i+1
		return
	if not event.is_pressed() or event.is_echo():
		return
	var key := 0
	if event is InputEventKey:
		key = event.physical_keycode
	elif event is InputEventJoypadButton:
		key = {JOY_BUTTON_DPAD_UP:KEY_UP,JOY_BUTTON_DPAD_DOWN:KEY_DOWN,JOY_BUTTON_DPAD_LEFT:KEY_LEFT,
			JOY_BUTTON_DPAD_RIGHT:KEY_RIGHT,JOY_BUTTON_A:KEY_ENTER,JOY_BUTTON_LEFT_SHOULDER:KEY_Q,
			JOY_BUTTON_RIGHT_SHOULDER:KEY_E,JOY_BUTTON_X:KEY_DELETE,JOY_BUTTON_B:KEY_ESCAPE}.get(event.button_index,0)
	pointer = Vector2(-1,-1)
	match key:
		KEY_UP: _select(selected-5)
		KEY_DOWN: _select(selected+5)
		KEY_LEFT: _select(selected-1)
		KEY_RIGHT: _select(selected+1)
		KEY_ESCAPE: closed.emit()
		KEY_ENTER,KEY_SPACE: _apply(selected)
		KEY_DELETE: _apply(-1)
		KEY_Q,KEY_E:
			if pet.level(selected)>=3:
				branch = 1 if key==KEY_Q else 2
	queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(0,0,640,360),Color("0a0716d6"))
	frame(Rect2(38,21,564,311),GOLD)
	label("Спутники",65,56,19,GOLD)
	middle("В отряде   ·   "+(Ally.PACK[pet.active][0] if pet.active>=0 else "Нет"),437,52,12,JADE,204)
	button("×",EXIT,EXIT.has_point(pointer))
	for i in Ally.PACK.size():
		var r := tile(i)
		var tint := Color(Ally.PACK[i][1])
		var hot := i==selected or r.has_point(pointer)
		frame(r,GOLD if i==selected else (tint if hot else TRIM),INK.lerp(tint,0.2 if hot else 0.06))
		Ally.portrait(self,i,r.get_center()-Vector2(0,1),3)
		label(str(pet.level(i)),r.position.x+4,r.end.y-5,9,CREAM)
		if pet.active==i:
			gem(r.end.x-6,r.position.y+6,4,JADE)
	button("Отправиться в одиночку",REST,REST.has_point(pointer))
	frame(Rect2(339,74,242,242))
	var data: Array = Ally.PACK[selected]
	var hue := Color(data[1])
	var rank: int = pet.level(selected)
	draw_circle(Vector2(385,113),30,INK)
	draw_arc(Vector2(385,113),30,0,TAU,32,hue)
	Ally.portrait(self,selected,Vector2(385,114),5)
	label(data[0],431,105,16,hue)
	label(Ally.TYPES[selected/3]+"   ·   Ур. %d"%rank,431,122,11,CREAM)
	var xp := "Высший уровень"
	if rank<Ally.MAX_LEVEL:
		xp = "До уровня   ·   %d уб."%(Ally.threshold(rank+1)-pet.points[selected])
	label(xp,431,139,10,DIM)
	middle(data[2],460,163,13,GOLD,210)
	var power := roundi((int(data[5])+rank-1)*(1.35 if branch==1 else 1.0))
	middle("Урон %d   ·   Каждые %.1f с"%[power,data[6]],460,181,11,CREAM,211)
	button(shortcut("Q")+"   Охота",path_box(0),branch==1)
	button(shortcut("E")+"   Защита",path_box(1),branch==2)
	var help := "Ветви откроются на 3 уровне"
	if rank>=3:
		help = ["Выберите ветвь развития","+35% к урону спутника","Щит на %d HP при атаке"%(3+rank/3)][branch]
	middle(help,460,249,11,JADE if branch else DIM,207)
	button("Взять в отряд" if pet.active!=selected else "Применить",APPLY,APPLY.has_point(pointer))
