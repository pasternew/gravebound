extends "res://ui/panel.gd"

const TreeModel = preload("res://progression/tree.gd")
const Boons = preload("res://progression/boons.gd")
const DB = preload("res://items/catalog.gd")
const TINTS := ["ff9a61","91beff","da96ee","79dfb3","b2a1ff","ffd781"]
const CRESTS := [10,12,7,11,15,3]
const EXIT := Rect2(598,11,29,26)
const BUY := Rect2(432,261,181,32)
const RESET := Rect2(432,300,181,32)
const OFF := Color("242038")
const THREAD := Color("493849")
const GLOW := Color("302941")
signal closed
var hero: Node
var model: TreeModel
var school := 0
var selected := 0
var hover := -1
var reset_armed := false
var mouse := Vector2(-1,-1)
var glow := preload("res://ui/focus_glow.gd").new()

func _process(dt: float) -> void:
	if is_visible_in_tree():
		glow.update(self,hover if hover>=0 else selected,dt,hero.combat.field.effects.reduced)

func setup(actor: Node) -> void:
	hero = actor
	model = hero.tree
	model.changed.connect(queue_redraw)
	hide()

func open() -> void:
	mouse = Vector2(-1,-1)
	hover = -1
	reset_armed = false
	show()
	queue_redraw()

func _tab(i: int) -> Rect2:
	return Rect2(16+102*i,44,100,30)

func _center(local: int) -> Vector2:
	var row := local/6
	var col := local%6
	var offset := [0,6,0,-5,2,0][row] as int
	return Vector2(59+62*col+(offset if col%2==0 else -offset),103+43*row)

func _at(point: Vector2) -> int:
	for i in 36:
		if _center(i).distance_squared_to(point)<19*19:
			return 36*school+i
	return -1

func _switch(next: int) -> void:
	school = posmod(next,6)
	selected = school*36
	hover = -1
	reset_armed = false

func _activate(id: int) -> void:
	reset_armed = false
	if model.learn(id):
		hero.combat.field.sound.play(&"level",1.3)

func _refund() -> void:
	if not model.learned.size():
		return
	if reset_armed:
		reset_armed = false
		model.reset()
		hero.combat.field.sound.play(&"gate")
	else:
		reset_armed = true

func handle(event: InputEvent) -> void:
	if event is InputEventMouse:
		mouse = event.position
		hover = _at(mouse)
		if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
			if EXIT.has_point(mouse):
				closed.emit()
				return
			if RESET.has_point(mouse):
				_refund()
			elif BUY.has_point(mouse):
				_activate(selected)
			elif hover>=0:
				selected = hover
				reset_armed = false
				if event.double_click:
					_activate(selected)
			else:
				reset_armed = false
				for i in 6:
					if _tab(i).has_point(mouse):
						_switch(i)
	elif (event is InputEventKey or event is InputEventJoypadButton) and event.pressed and not event.is_echo():
		hover = -1
		mouse = Vector2(-1,-1)
		var key: int = event.physical_keycode if event is InputEventKey else {
			JOY_BUTTON_LEFT_SHOULDER:KEY_Q,JOY_BUTTON_RIGHT_SHOULDER:KEY_E,
			JOY_BUTTON_Y:KEY_R,JOY_BUTTON_A:KEY_SPACE,JOY_BUTTON_B:KEY_ESCAPE,
			JOY_BUTTON_DPAD_RIGHT:KEY_RIGHT,JOY_BUTTON_DPAD_LEFT:KEY_LEFT,
			JOY_BUTTON_DPAD_UP:KEY_UP,JOY_BUTTON_DPAD_DOWN:KEY_DOWN
		}.get(event.button_index,0)
		if key!=KEY_R:
			reset_armed = false
		match key:
			KEY_LEFT: selected += -1 if selected%6 else 5
			KEY_RIGHT: selected += 1 if selected%6!=5 else -5
			KEY_UP: selected += -6 if selected%36>=6 else 30
			KEY_DOWN: selected += 6 if selected%36<30 else -30
			KEY_Q: _switch(school-1)
			KEY_E: _switch(school+1)
			KEY_SPACE,KEY_ENTER: _activate(selected)
			KEY_R: _refund()
			KEY_ESCAPE:
				if event is InputEventJoypadButton:
					closed.emit()
	queue_redraw()

func _draw() -> void:
	var tint := Color(TINTS[school])
	draw_rect(Rect2(0,0,640,360),Color("080614d6"))
	frame(Rect2(8,7,624,346),GOLD)
	label("ДРЕВО НАВЫКОВ",25,31,14,GOLD)
	label("Уровень  %d"%hero.level,196,30,12,CREAM)
	label("Изучено  %d / %d"%[model.learned.size(),model.NODES.size()],324,30,12,DIM)
	gem(481,26,4,JADE)
	label("Очки  %d"%model.available(),495,30,12,JADE)
	button("×",EXIT,EXIT.has_point(mouse))
	for i in 6:
		var tab := _tab(i)
		var color := Color(TINTS[i])
		var lit := i==school or tab.has_point(mouse)
		frame(tab,color if lit else THREAD,BASE.lightened(0.06) if lit else INK)
		DB.icon(self,CRESTS[i],tab.position+Vector2(15,15),20)
		middle(model.SCHOOLS[i],tab.position.x+59,tab.position.y+19,10,color if lit else DIM,77)
		if i==school:
			gem(tab.position.x+50,tab.end.y,4,color)
	frame(Rect2(16,79,398,263),THREAD,INK)
	frame(Rect2(416,79,208,263),TRIM,Color("181426"))
	for j in 182:
		var p := Vector2(25+j*223%374,89+(j*79+j*j)%245)
		draw_rect(Rect2(p,Vector2.ONE),Color(tint,0.12+(j%8)*0.051))
	var focus := hover if hover>=0 else selected
	for i in 36:
		var id := 36*school+i
		for parent in model.needs(id):
			var color := THREAD
			if model.learned.has(parent):
				color = tint if model.learned.has(id) else tint.darkened(0.45)
			if id==focus:
				color = JADE if model.learned.has(parent) else RED
			var a := _center(parent%36)
			var b := _center(i)
			draw_line(a,b,INK,4)
			draw_line(a,b,color,2)
			if id==focus:
				gem(lerpf(a.x,b.x,0.60),lerpf(a.y,b.y,0.60),3,color)
	for i in 36:
		var id := 36*school+i
		var p := _center(i)
		var learned := model.learned.has(id)
		var lit := learned or model.can_learn(id)
		var item: Array = model.NODES[id]
		var color := tint if lit else Color("524557")
		var radius := 17 if i>=30 else 15
		if id==focus or learned:
			draw_circle(p,radius+4,Color(color,0.23))
		draw_circle(p,radius+2,INK)
		draw_circle(p,radius,color)
		draw_circle(p,radius-(2 if learned else 1),color.darkened(0.66) if learned else OFF)
		if i>=18:
			for side in [-1,1]:
				gem(p.x+side*radius,p.y,3,color)
				if i>=30:
					gem(p.x,p.y+side*radius,3,color)
		var key: String = item[1].keys()[0]
		DB.icon(self,Boons.ICONS[key],p,26+glow.lift(id),Color.WHITE if lit or id==focus else Color("87798b"))
		if learned:
			gem(p.x+10,p.y+10,4,JADE)
		if id==focus:
			for k in 4:
				var phase := k*PI/2+(1.0-glow.amount)*0.46
				draw_arc(p,radius+3,phase+0.25,phase+1.32,8,CREAM,2)
	_details(focus,tint)

func _details(id: int,tint: Color) -> void:
	var node: Array = model.NODES[id]
	var key: String = node[1].keys()[0]
	var tier := "Ключевой" if id%36>=30 else ("Продвинутый" if id%36>=18 else "Обычный")
	DB.icon(self,Boons.ICONS[key],Vector2(445,103),34)
	label(tier,466,107,11,tint)
	label("%d очк."%model.price(id),565,107,11,GOLD)
	middle(node[0],521,136,13,CREAM,188)
	var y := 156
	for stat in node[1]:
		label(Boons.LABELS[stat],434,y,11,DIM)
		label(Boons.value(stat,node[1][stat]),560,y,11,JADE,47,HORIZONTAL_ALIGNMENT_RIGHT)
		y += 15
	if node.size()==3:
		var rule: Array = node[2]
		middle("За каждые %d из дерева"%rule[1],521,172,10,GOLD,188)
		middle("%s  →  %s  %s"%[Boons.LABELS[rule[0]],Boons.LABELS[rule[2]],Boons.value(rule[2],rule[3])],521,187,10,JADE,190)
	draw_line(Vector2(438,196),Vector2(602,196),THREAD)
	var parents := model.needs(id)
	if parents.is_empty():
		middle("Начальный узел",521,230,12,DIM)
	else:
		middle(model.TRIGGERS.get(id,"Зависимости"),521,212,10,GOLD if id in model.TRIGGERS else DIM,191)
		for j in parents.size():
			var parent := parents[j]
			middle(model.NODES[parent][0],521,229+j*15,11,JADE if model.learned.has(parent) else RED,184)
	var status := "Изучено" if model.learned.has(id) else "Изучить"
	if not model.learned.has(id) and not model.can_learn(id):
		status = "Мало очков" if model.available()<model.price(id) else "Заблокировано"
	if id==selected and model.can_learn(id):
		button(status,BUY,BUY.has_point(mouse))
	else:
		middle(status,522,280,12,JADE if model.learned.has(id) else GOLD)
	if not model.learned.is_empty():
		button("Подтвердить сброс" if reset_armed else "Вернуть %d очк."%model.spent(),RESET,reset_armed or RESET.has_point(mouse))
	else:
		middle("2 очка за уровень",522,319,11,DIM,180)
