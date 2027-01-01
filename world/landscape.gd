extends Node2D

const Art = preload("res://world/threshold.gd")
const WEATHER := [Art.Air.CINDER,Art.Air.SOUL,Art.Air.FROST,Art.Air.CINDER,Art.Air.WISP]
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
	Art.drift(self,Rect2(0,0,896,544),WEATHER[zone],time,[25,19,63,34,15][zone],Vector2.INF)
	for x in [154,294,602,742]:
		for y in [88,475]:
			for i in 4:
				var pos := Vector2(x+sin(i*7+time*2)*4,y-fposmod(time*14+i*8+x,33))
				draw_rect(Rect2(pos.round(),Vector2(2,2)),GLOW[zone])
