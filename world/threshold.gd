extends RefCounted

const SHEET := preload("res://art/threshold.png")
enum Way { FORWARD, HOME, HIDDEN }
enum Air { MOTH, LEAF, FROST, CINDER, SOUL, WISP }

static func frame(seconds: float, reduced: bool) -> int:
	return 0 if reduced else int(seconds*12)%24

static func vista(canvas: CanvasItem, theme: int, tick: int) -> void:
	canvas.draw_texture_rect_region(SHEET,Rect2(-36,-69,72,84),Rect2(72*tick,84*theme,72,84))

static func way(canvas: CanvasItem, point: Vector2, theme: int, tick: int) -> void:
	canvas.draw_texture_rect_region(SHEET,Rect2(point.round()-Vector2(26,26),Vector2(52,52)),
		Rect2(52*tick,252+52*theme,52,52))

static func air(canvas: CanvasItem, point: Vector2, kind: int, tick: int, opacity: float) -> void:
	canvas.draw_texture_rect_region(SHEET,Rect2(point.round()-Vector2(8,8),Vector2(16,16)),
		Rect2(16*(tick%24),408+16*kind,16,16),Color(1,1,1,opacity))

# Scatter in map space so a camera shake or pan doesn't drag the whole field.
static func drift(canvas: CanvasItem, area: Rect2, kind: int, seconds: float, count: int, focus: Vector2) -> void:
	var falling := kind==Air.LEAF or kind==Air.FROST
	for i in count:
		var t := seconds*(0.7+i%7*0.09)
		var x := i*197+sin(i+t)*12+t*(19 if falling else 4)
		var y := i*137+i*i*7+t*(27 if falling else -13)
		var tile := kind
		if kind==Air.MOTH or (kind==Air.LEAF and i%3==0):
			tile = Air.MOTH
			x = i*197+sin(i+t)*26
			y = i*137+cos(t*1.5+i)*11+cos(t*3)*3
		var pos := area.position+Vector2(fposmod(x,area.size.x),fposmod(y,area.size.y))
		var opacity := 0.58+sin(i+t*2)*0.21
		if pos.distance_squared_to(focus)<56*56:
			opacity *= 0.16
		air(canvas,pos,tile,int(t*(49 if tile==Air.MOTH else 16))+i*7,opacity)

static func raven(canvas: Node2D, perch: Vector2, seconds: float, flight: float) -> void:
	var pos := perch
	var tick := int(seconds*7)%12
	var direction := 1
	if flight>=0:
		direction = -1
		tick = 12+int(flight*31)%12
		pos += Vector2(-134*flight,-68*flight-38*flight*flight)
	if flight<0.45:
		var opacity := 0.44*(1.0-maxf(0,flight)/0.45)
		canvas.draw_rect(Rect2(Vector2(roundf(pos.x)-8,perch.y),Vector2(17,2)),Color("100d20",opacity))
	canvas.draw_set_transform(pos.round(),0,Vector2(direction,1))
	canvas.draw_texture_rect_region(SHEET,Rect2(-24,-32,48,48),Rect2(48*tick,504,48,48))
	canvas.draw_set_transform(Vector2.ZERO)
