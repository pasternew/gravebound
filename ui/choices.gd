extends "res://ui/progression_art.gd"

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
		button(shortcut("draft_R")+"   Обновить   ·   %d"%model.rerolls,REROLL,REROLL.has_point(mouse))
	else:
		middle("Нет замен",219,325,11,DIM)
	if model.bans:
		button(shortcut("draft_B")+"   Отмена" if removing else shortcut("draft_B")+"   Исключить   ·   %d"%model.bans,BAN,removing or BAN.has_point(mouse))
	else:
		middle("Нет исключений",420,325,11,DIM)

# Weather follows the elemental school. Rarity only affects the lettering and border.
func _sky(cx: int, school: int, color: Color) -> void:
	abbey(Rect2(cx-90,63,180,73),color,school,school in [3,9],school in [4,5])
	for side in [-1,1]:
		var edge: int = cx+side*90
		match school:
			0,1,8: # Embers, snow, or spores.
				for i in 12:
					var x: int = edge-side*(5+i*23%50)
					var y := 129-(i*19)%(53 if school==1 else 31)
					var fleck := Color(color,0.45+0.15*(i%4))
					if school==8:
						draw_circle(Vector2(x,y),2,Color(color,0.18))
					draw_rect(Rect2(x,y,1,2 if school==0 else 1),fleck)
			2: # Forked lightning.
				var start := Vector2(edge-side*22,69)
				draw_polyline([start,start+Vector2(5,9),start+Vector2(2,9),start+Vector2(11,20),
					start+Vector2(9,21),start+Vector2(14,30)],color)
				draw_line(start+Vector2(5,13),start+Vector2(-1,20),color)
			3,9: # A flock crossing the eclipse.
				for i in 3:
					var p := Vector2(edge-side*(32+i*10),89+i*11%16)
					draw_polyline([p+Vector2(-3,-1),p+Vector2(-1,-1),p+Vector2(0,1),p+Vector2(2,-1),p+Vector2(4,-1)],INK,2)
			4,5:
				for i in 3:
					var x: int = edge-side*(9+i*17)
					var y := 130+i*7%4
					var h := 11-i*3
					draw_rect(Rect2(x-1,y-h,3,h+3),INK)
					draw_rect(Rect2(x-4,y-h+2,9,2),INK)
					draw_rect(Rect2(x,y-h,1,2),color)
			6,7:
				for i in 6:
					var x: int = edge-side*(15+i*17%38)
					var y := 89+i*11%29
					draw_rect(Rect2(x-6,y,12,1),Color(color,0.37))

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
	frame(rect,edge,VELVET.lerp(color,0.07 if hot else 0.015))
	_sky(cx,school,color)
	reliquary(Vector2(cx,109),28,color)
	DB.icon(self,Boons.ICONS[key],Vector2(cx,109),42+glow.lift(index,6))
	bevel(Rect2(cx-52,59,104,18),7,tint.darkened(0.45))
	bevel(Rect2(cx-50,59,100,17),6,INK)
	middle(DB.RANKS[info[1]],cx,72,11,tint)
	middle(info[0],cx,156,14,CREAM,181)
	draw_rect(Rect2(cx-78,167,156,1),Color(edge,0.43))
	var n := model.rank(id)
	for k in 3:
		var x := cx-14+14*k
		gem(x,167,6,INK)
		gem(x,167,5,JADE if k<n else (GOLD if n==k else OXIDE))
		if k>n:
			draw_rect(Rect2(x-1,166,2,2),INK)
	var y: int = 185+(3-info[2].size())*7
	for stat in info[2]:
		label(Boons.LABELS[stat],cx-78,y,12,CREAM)
		label(Boons.value(stat,info[2][stat]),cx+25,y,12,JADE,53,HORIZONTAL_ALIGNMENT_RIGHT)
		y += 14
	filigree(cx,219,79,edge)
	var partner := id^1
	var bond: Dictionary = model.bond(id)
	var stat: String = bond.keys()[0]
	var active := model.rank(partner)>0
	var evolved := school<10 and active and model.rank(partner)+model.rank(id)>=2
	var caption: String = "Связь  ·  "+model.CARDS[partner][0]
	if model.excluded.has(partner) and not active:
		caption = "Пара исключена"
	middle(caption,cx,234,10,JADE if active else DIM,181)
	var boost: String = Boons.LABELS[stat]+" "+Boons.value(stat,bond[stat])
	if school<10:
		boost += "   ·   "+("Эволюция" if evolved else "II + I")
	middle(boost,cx,248,11,GOLD if active else DIM,180)
	if school<10:
		middle("Эхо  ·  повтор через 0,38 с",cx,262,10,color if evolved else DIM,180)
	bevel(Rect2(cx-85,268,170,19),8,edge.darkened(0.35) if hot else OXIDE)
	bevel(Rect2(cx-83,269,166,17),7,Color("652732") if hot else INK)
	middle("Исключить" if removing else "Взять   ·   "+shortcut("draft_"+str(index+1)),cx,282,11,edge if hot else CREAM)
