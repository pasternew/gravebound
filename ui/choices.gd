extends "res://ui/panel.gd"

const Draft = preload("res://progression/draft.gd")
const Boons = preload("res://progression/boons.gd")
const DB = preload("res://items/catalog.gd")
const REROLL := Rect2(125,302,188,35)
const BAN := Rect2(326,302,188,35)
signal closed
var hero: Node
var model: Draft
var focus := 0
var mouse := Vector2(-1,-1)
var removing := false
var glow := preload("res://ui/focus_glow.gd").new()

func _process(dt: float) -> void:
	if is_visible_in_tree():
		glow.update(self,focus,dt,hero.combat.field.effects.reduced)

func setup(actor: Node) -> void:
	hero = actor
	model = actor.draft
	hide()

func open() -> void:
	if not model.pending:
		return
	focus = 0
	removing = false
	mouse = Vector2(-1,-1)
	show()
	queue_redraw()

func _area(i: int) -> Rect2:
	return Rect2(22+i*201,54,194,238)

func _take(index: int) -> void:
	if removing:
		if model.ban(index):
			hero.combat.field.sound.play(&"break",1.3)
			removing = false
	elif model.pick(index):
		hero.combat.field.sound.play(&"level")
		focus = 0
		if not model.pending:
			hide()
			closed.emit()

func _shuffle() -> void:
	if model.reroll():
		removing = false
		hero.combat.field.sound.play(&"gate",1.3)

func _remove() -> void:
	if model.bans>0:
		removing = not removing

func handle(event: InputEvent) -> void:
	if not visible or not model.pending:
		return
	if event is InputEventMouse:
		mouse = event.position
		for i in model.offers.size():
			if _area(i).has_point(mouse):
				focus = i
		if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT and not event.double_click:
			if REROLL.has_point(mouse):
				_shuffle()
			elif BAN.has_point(mouse):
				_remove()
			elif _area(focus).has_point(mouse):
				_take(focus)
	elif (event is InputEventKey or event is InputEventJoypadButton) and event.pressed and not event.is_echo():
		mouse = Vector2(-1,-1)
		var key: int = event.physical_keycode if event is InputEventKey else {
			JOY_BUTTON_X:KEY_R,JOY_BUTTON_Y:KEY_B,JOY_BUTTON_A:KEY_SPACE,JOY_BUTTON_B:KEY_ESCAPE,
			JOY_BUTTON_DPAD_RIGHT:KEY_RIGHT,JOY_BUTTON_DPAD_LEFT:KEY_LEFT
		}.get(event.button_index,0)
		match key:
			KEY_LEFT: focus = posmod(focus-1,model.offers.size())
			KEY_RIGHT: focus = (focus+1)%model.offers.size()
			KEY_1,KEY_2,KEY_3: _take(key-KEY_1)
			KEY_SPACE,KEY_ENTER: _take(focus)
			KEY_R: _shuffle()
			KEY_B: _remove()
			KEY_ESCAPE: removing = false
	queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(0,0,640,360),Color("080614e8"))
	middle("УРОВЕНЬ ЗАБЕГА   %d"%(model.level-model.pending+1),320,25,17,GOLD,370)
	middle("Исключите карту до конца забега" if removing else "Выберите один дар",320,43,12,RED if removing else CREAM,378)
	for side in [-1,1]:
		draw_line(Vector2(320+side*122,20),Vector2(320+side*217,20),TRIM)
		gem(320+side*122,20,4,GOLD)
	if model.pending>1:
		label("Выборов  %d"%model.pending,540,27,11,JADE)
	for i in model.offers.size():
		draw_set_transform(Vector2(0,-glow.lift(i,3)))
		_card(i,model.offers[i])
	draw_set_transform(Vector2.ZERO)
	if model.rerolls:
		button("R   Обновить   ·   %d"%model.rerolls,REROLL,REROLL.has_point(mouse))
	else:
		middle("Нет замен",219,325,11,DIM)
	if model.bans:
		button("B   Отмена" if removing else "B   Исключить   ·   %d"%model.bans,BAN,removing or BAN.has_point(mouse))
	else:
		middle("Нет исключений",420,325,11,DIM)

func _card(index: int,id: int) -> void:
	var rect := _area(index)
	var hot := index==focus
	var info: Array = model.CARDS[id]
	var tint: Color = DB.COLORS[info[1]]
	var school := mini(10,id/10)
	var color := Color(Boons.HUES[school])
	var cx := roundi(rect.get_center().x)
	var key: String = info[2].keys()[0]
	var edge := (RED if removing else GOLD) if hot else tint.darkened(0.35)
	frame(rect,edge,Color("141123").lerp(tint,0.12 if hot else 0.045))
	for i in 4:
		var x := rect.position.x+7 if i%2 else rect.end.x-7
		var y := 61 if i<2 else 285
		gem(x,y,4,edge)
	middle(DB.RANKS[info[1]],cx,78,11,tint)
	draw_circle(Vector2(cx,113),28,INK)
	for r in 5:
		draw_circle(Vector2(cx,113),31-r*5,Color(color,0.07))
	draw_arc(Vector2(cx,113),26,0,TAU,36,color)
	for k in 6:
		var p := Vector2(cx,113)+Vector2.from_angle(k*TAU/6)*27
		gem(p.x,p.y,2,color)
	DB.icon(self,Boons.ICONS[key],Vector2(cx,113),42+glow.lift(index,6))
	middle(info[0],cx,159,13,CREAM,180)
	for k in 3:
		var n := model.rank(id)
		var hue := JADE if k<n else (GOLD if n==k else TRIM)
		gem(cx-13+13*k,170,4,hue)
	var y := 185
	for stat in info[2]:
		label(Boons.LABELS[stat],cx-78,y,11,DIM)
		label(Boons.value(stat,info[2][stat]),cx+25,y,11,JADE,53,HORIZONTAL_ALIGNMENT_RIGHT)
		y += 14
	draw_line(Vector2(cx-72,220),Vector2(cx+72,220),edge)
	var partner := id^1
	var bond: Dictionary = model.bond(id)
	var stat: String = bond.keys()[0]
	var active := model.rank(partner)>0
	var evolved := school<10 and active and model.rank(partner)+model.rank(id)>=2
	var caption: String = "Связь  ·  "+model.CARDS[partner][0]
	if model.excluded.has(partner) and not active:
		caption = "Пара исключена"
	middle(caption,cx,236,10,JADE if active else DIM,181)
	var boost: String = Boons.LABELS[stat]+" "+Boons.value(stat,bond[stat])
	if school<10:
		boost += "   ·   "+("Эволюция" if evolved else "II + I")
	middle(boost,cx,251,11,GOLD if active else DIM,180)
	if school<10:
		middle("Эхо  ·  повтор через 0,38 с",cx,268,10,color if evolved else DIM,180)
	middle("Исключить" if removing else "Взять   ·   %d"%(index+1),cx,284,11,edge if hot else CREAM)
