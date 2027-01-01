extends "res://ui/progression_art.gd"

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
# A distinct seal for the six talents that change combat behaviour.
const SEALS := [
	["#...........#","##.........##",".##.......##.",".+##.....##+.","..+##...##+..","...+##.##+...","....+###+....","..#..+#+..#..","...#.##.##...","...##...##...","..#+.#.#.+#..",".#+.......+#.","#...........#"],
	["......#......",".....##......",".....#+#.....","...#.#+##....","..##.#+.##...","..#####..##..",".##++###.##..",".#+..+#++##..",".#+..##..+#..",".##.##...+#..","..###+..##...","...+####+....",".....++......"],
	["......#......","....##+##....","...#+...+#...","..#+.....+#..",".#+.......+#.",".#.##...##.#.",".+..+#.#+..+.",".+.#.....#.+.","...+##.##....","..+..+#+..+..",".#..#.+.#..#.","....+...+....",".....+.+....."],
	["......#......",".....###.....","....#####....","...#..#..#...","#.....#.....#","###...#...###","####..#..####",".#.+..#..+.#.","..#...#...#..","...#..#..#...","....#.#.#....",".....###.....","......#......"],
	["......#......","#..#.###.#..#","##.#.#+#.#.##",".###+###++++.",".+###+.+###+.","..+#######+..","..#+.....+#..","..#.##.##.#..","..+..#.#..+..","...##.+.##...","....#+.+#....","....+.#.+....","......+......"],
	["......#......","...###+###...","###+..#..+###","#+....#....+#","#+..#####..+#",".#...+#....#.",".#+...#...+#.",".#+...#...+#.","..#+..#..+#..","...#+.#.+#...","....#+.+#....",".....#+#.....","......#......"],
]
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
	for i in 6:
		var x := 59+i*62
		bevel(Rect2(x-24,85,48,249),13,INK.lerp(tint,0.04))
		draw_rect(Rect2(x-1,91,2,237),Color(tint,0.05))
	for y in [210,296]:
		for side in [-1,1]:
			var x := 31 if side<0 else 399
			gem(x,y,5,BRASS)
			draw_rect(Rect2(x-1,y-8,2,17),BRASS)
			gem(x,y,3,tint)
	var focus := hover if hover>=0 else selected
	# Paint the complete ancestry last so crossings never obscure the chosen path.
	var lineage := {focus:true}
	for i in range(focus%36,-1,-1):
		var id := school*36+i
		if id in lineage:
			for parent in model.needs(id):
				lineage[parent] = true
	for active in [false,true]:
		for i in 36:
			var id := school*36+i
			if (id in lineage)==active:
				_links(id,active,tint)
	for i in 36:
		var id := school*36+i
		_socket(id,id==focus,tint,id in lineage)
	_details(focus,tint)

func _links(id: int,active: bool,tint: Color) -> void:
	for parent in model.needs(id):
		var color := THREAD
		if model.learned.has(parent):
			color = tint if model.learned.has(id) else tint.darkened(0.4)
		if active:
			color = JADE if model.learned.has(parent) else RED
		var a := _center(parent%36)
		var b := _center(id%36)
		draw_line(a,b,INK,5)
		draw_line(a,b,color.darkened(0.36),3)
		draw_line(a,b,color)
		if active and absf(a.x-b.x)>10:
			var p := a.lerp(b,0.66).round()
			gem(p.x,p.y,3,color)

func _talent_icon(id: int, p: Vector2, size: int, lit: bool) -> void:
	var light := Color.WHITE if lit else Color("9f91a7")
	if id not in model.TRIGGERS:
		var key: String = model.NODES[id][1].keys()[0]
		DB.icon(self,Boons.ICONS[key],p,size,light)
		return
	var hue := Color(TINTS[school])
	for row in 13:
		for col in 13:
			var ch: String = SEALS[school][row][col]
			if ch!=".":
				var color := hue.darkened(0.36) if ch=="+" else hue.lerp(CREAM,1.0-row/13.0)
				draw_rect(Rect2(p+Vector2(col*2-13,row*2-13),Vector2(2,2)),color*light)

func _socket(id: int,hot: bool,tint: Color,on_path: bool) -> void:
	var i := id%36
	var p := _center(i)
	var learned := model.learned.has(id)
	var lit := learned or model.can_learn(id)
	var color := (JADE if learned else tint) if lit else Color("57465d")
	var fill := INK.lerp(tint,0.24 if learned else 0.10) if lit else OFF
	if on_path:
		draw_circle(p,20,Color(color,0.23))
	if i<18:
		draw_circle(p,16,INK)
		draw_circle(p,15,color)
		draw_circle(p,14,fill)
	else:
		var key := i>=30
		var r := Rect2(p-Vector2(16,16),Vector2(32,32))
		var cut := 10 if key else 5
		bevel(r.grow(1),cut+1,INK)
		bevel(r,cut,color)
		bevel(r.grow(-2),cut-1,fill)
		for side in [-1,1]:
			gem(p.x+side*16,p.y,4 if key else 2,color)
			if key:
				gem(p.x,p.y+side*16,4,color)
	_talent_icon(id,p,26+glow.lift(id),lit or hot)
	if learned:
		var mark := p+Vector2(11,11)
		gem(mark.x,mark.y,7,INK)
		draw_polyline([mark+Vector2(-3,-1),mark+Vector2(-1,2),mark+Vector2(3,-3)],JADE,2)
	if hot:
		for sx in [-1,1]:
			for sy in [-1,1]:
				var corner := p+Vector2(sx,sy)*(20-glow.lift(id,3))
				draw_line(corner,corner-Vector2(sx*7,0),GOLD,2)
				draw_line(corner,corner-Vector2(0,sy*7),GOLD,2)

func _details(id: int,tint: Color) -> void:
	var node: Array = model.NODES[id]
	var tier := "Ключевой" if id%36>=30 else ("Продвинутый" if id%36>=18 else "Обычный")
	abbey(Rect2(423,86,194,53),tint,school)
	reliquary(Vector2(520,111),21,tint)
	_talent_icon(id,Vector2(520,111),34,true)
	middle(node[0],520,153,13,CREAM,188)
	middle("%s   ·   %d очк."%[tier,model.price(id)],520,167,10,tint,188)
	var y := 182
	for stat in node[1]:
		label(Boons.LABELS[stat],434,y,11,DIM)
		label(Boons.value(stat,node[1][stat]),560,y,11,JADE,47,HORIZONTAL_ALIGNMENT_RIGHT)
		y += 13
	if node.size()==3:
		var rule: Array = node[2]
		middle("За каждые %d из дерева"%rule[1],521,195,10,GOLD,188)
		middle("%s  →  %s  %s"%[Boons.LABELS[rule[0]],Boons.LABELS[rule[2]],Boons.value(rule[2],rule[3])],521,208,10,JADE,190)
	filigree(520,214,84,tint)
	var parents := model.needs(id)
	if parents.is_empty():
		middle("Начальный узел",521,242,12,DIM)
	else:
		middle(model.TRIGGERS.get(id,"Зависимости"),521,229,10,GOLD if id in model.TRIGGERS else DIM,191)
		for j in parents.size():
			var parent := parents[j]
			middle(model.NODES[parent][0],521,243+j*13,11,JADE if model.learned.has(parent) else RED,184)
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
