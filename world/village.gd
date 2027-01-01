extends Node2D

const ATLAS := preload("res://art/bazaar.png")
const ORIGIN := Vector2(1024,0)
const POINTS := [Vector2(174,146),Vector2(466,146),Vector2(166,365),Vector2(474,365),Vector2(532,230),Vector2(318,405),Vector2(223,232)]
const TITLES := ["Кузнец","Портная","Алхимик","Оружейник","Коллекционер","Хранилище","Задания"]
const TINT := ["ff9544","ff83a0","5cf3b0","90caff","c593ff","f4be5c","f4be5c"]
var nearby := -1
var court: Node
var clock := 0.0
var sprites: Array[Sprite2D] = []

func point(i: int) -> Vector2:
	return ORIGIN+POINTS[i]

func setup(owner_court: Node) -> void:
	court = owner_court
	position = ORIGIN
	z_index = 3
	for i in POINTS.size():
		var stall := Sprite2D.new()
		stall.texture = ATLAS
		stall.hframes = 7
		stall.vframes = 8
		stall.frame = i
		stall.offset = Vector2(0,-29)
		stall.position = point(i)
		court.get_node("Actors").add_child(stall)
		sprites.append(stall)
		court._solid(point(i)-Vector2(0,9),Vector2(55,16))
		court._light(point(i)-Vector2(0,16),Color(TINT[i]),0.69,0.16)

func _process(dt: float) -> void:
	visible = court.arena.safe
	if not visible:
		return
	clock += dt
	for i in sprites.size():
		var rel: Vector2 = court.player.position-point(i)
		var behind := absf(rel.x)<43 and rel.y<0 and rel.y> -64
		var sprite := sprites[i]
		sprite.frame = i+7*((int(clock*(7 if i==0 else 4))+3*i)%8)
		sprite.modulate.a = move_toward(sprite.modulate.a,0.4 if behind else 1.0,dt*5)
	queue_redraw()

func _draw() -> void:
	for i in POINTS.size():
		var pos: Vector2 = POINTS[i]
		var tint := Color(TINT[i])
		var lit := nearby==i
		var level := 1
		if i<5:
			level = court.town.levels[i]
		if lit or level>1:
			for side in [-1,1]:
				var foot := pos+Vector2(side*31,-3)
				var rise := 12 if level<3 else 22
				draw_line(foot,foot+Vector2.UP*rise,Color("25182b"),4)
				draw_line(foot,foot+Vector2.UP*rise,Color("db9052"),2)
				var lamp := foot+Vector2.UP*rise
				draw_circle(lamp,5,Color(tint,0.28))
				draw_circle(lamp,3,tint)
				draw_rect(Rect2(lamp-Vector2(1,2),Vector2(2,3)),Color.WHITE)
		if sprites[i].modulate.a<0.7 and not lit:
			continue
		var title: String = TITLES[i]
		if level>1:
			title += "  II" if level==2 else "  III"
		var font := ThemeDB.fallback_font
		var width := ceili(font.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,11).x)
		var key: String = court.get_parent().preferences.key_label("interact")
		var extra := ceili(font.get_string_size(key,0,-1,11).x)+10 if lit else 0
		var center := pos+Vector2(0,-54 if i>=5 else -67)
		var screen := get_global_transform_with_canvas()*center
		if not lit and (screen.y<58 or screen.y>335 or screen.x<55 or screen.x>585):
			continue
		var origin := center-Vector2((width+extra)/2+6,8)
		var box := Rect2(origin,Vector2(width+extra+12,17))
		draw_rect(box.grow(1),Color("120d1b"))
		draw_rect(box,Color("291828") if lit else Color("171327e6"))
		draw_line(box.position+Vector2(0,16),box.end-Vector2(0,1),tint if lit else tint.darkened(0.45))
		if lit:
			draw_rect(Rect2(origin+Vector2(2,1),Vector2(extra-2,14)),Color("964b2a"))
			draw_string(font,origin+Vector2(6,12),key,HORIZONTAL_ALIGNMENT_LEFT,-1,11,Color("fff0b0"))
		draw_string(font,origin+Vector2(extra+6,12),title,HORIZONTAL_ALIGNMENT_LEFT,-1,11,Color("ffe7aa") if lit else Color("e4cfc5"))
