extends Node2D

const GLOW := [Color("ff8637"),Color("7dffce"),Color("c4eeff"),Color("ff682e"),Color("d79bff")]
var reduced := false
var zone := -1
var time := 0.0
var sprites := Sprite2D.new()
const FLOORS := [
	preload("res://art/frontier_0.png"),preload("res://art/frontier_1.png"),
	preload("res://art/frontier_2.png"),preload("res://art/frontier_3.png"),
	preload("res://art/frontier_4.png")
]

static func backdrop(index: int) -> Texture2D:
	if index not in range(5):
		return null
	return FLOORS[index]

func setup(index: int) -> void:
	if not sprites.get_parent():
		sprites.centered = false
		sprites.z_index = -1
		add_child(sprites)
		z_index = -2
	zone = index
	time = 0.0
	sprites.texture = backdrop(index)
	visible = zone>=0
	set_process(visible)
	queue_redraw()

func _process(dt: float) -> void:
	if reduced and time==0:
		return
	time = 0.0 if reduced else time+dt
	queue_redraw()

func _draw() -> void:
	if zone<0 or reduced:
		return
	for i in (112 if zone==2 else 62):
		var t := time+i*7.8
		var point := Vector2(fposmod(i*193+sin(t)*13,896),fposmod(i*37-time*18,544))
		var size := Vector2(2,2)
		match zone:
			0:
				point.x += time*14
				point.x = fposmod(point.x,896)
				point.y = 544-point.y
				size.x = 2+roundf(sin(t))
			1: point.y += sin(t)*3
			2:
				point.x = fposmod(point.x-time*29,896)
				point.y = 544-fposmod(i*37-time*47,544)
			3: size.y = 3
			4: point = Vector2(448,288)+Vector2.from_angle(i*4.3+time*0.1)*Vector2(1.7,1)*(110+i*3)
		draw_rect(Rect2(point.round(),size),Color(GLOW[zone],0.4+sin(t*1.5)*0.32))
	for x in [154,294,602,742]:
		for y in [88,475]:
			for i in 4:
				var pos := Vector2(x+sin(i*7+time*2)*4,y-fposmod(time*14+i*8+x,33))
				draw_rect(Rect2(pos.round(),Vector2(2,2)),GLOW[zone])
