extends RefCounted

const SHEET := preload("res://art/embers.png")
const ROWS := {&"fire":0,&"ice":1,&"lightning":2,&"dark":3,&"blood":4,&"light":5,
	&"earth":6,&"wind":7,&"poison":8,&"void":9,&"arcane":10,&"steel":11,&"gold":12}

static func draw(canvas: Node2D, point: Vector2, element: StringName, frame: int, facing := 0.0, opacity := 1.0) -> void:
	var row: int = ROWS.get(element,ROWS.arcane)
	var rect := Rect2(frame*40,row*40,40,40)
	# Keep faces upright, aim elongated cels along the actual velocity.
	var angle := facing if element in [&"ice",&"fire",&"blood",&"earth"] or frame>=8 else 0.0
	canvas.draw_set_transform(point.round(),angle)
	canvas.draw_texture_rect_region(SHEET,Rect2(-20,-20,40,40),rect,Color(Color.WHITE,opacity))
	canvas.draw_set_transform(Vector2.ZERO)
