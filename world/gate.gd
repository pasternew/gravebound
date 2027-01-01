extends Node2D

const Art = preload("res://world/threshold.gd")
var reduced := false
var key := "E"
const ARCH := preload("res://art/arch.png")
const TRAINING := preload("res://art/training.png")
var haven := true
var expedition := false
var clock := 0.0
var nearby := false

func _process(dt: float) -> void:
	clock += dt
	queue_redraw()

func _draw() -> void:
	var training := haven and not expedition
	if training:
		draw_texture(TRAINING,Vector2(-32,-73))
	else:
		draw_texture(ARCH,Vector2(-64,-101))
		Art.vista(self,Art.Way.FORWARD if expedition else Art.Way.HOME,Art.frame(clock,reduced))
	if not nearby:
		return
	var title := "Безмолвный погост" if expedition else ("Тренировка" if haven else "Убежище")
	var font := ThemeDB.fallback_font
	var width := roundi(font.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,11).x)
	var cap := maxi(15,ceili(font.get_string_size(key,0,-1,10).x)+6)
	var at := Vector2(-floorf((width+cap+15)*0.5),-86 if not training else -77)
	draw_rect(Rect2(at-Vector2(0,12),Vector2(width+cap+15,19)),Color("100e1ef5"))
	draw_rect(Rect2(at+Vector2(3,-9),Vector2(cap,13)),Color("764832"))
	draw_rect(Rect2(at+Vector2(4,-8),Vector2(cap-2,11)),Color("291b29"))
	draw_string(font,at+Vector2(3,1),key,HORIZONTAL_ALIGNMENT_CENTER,cap,10,Color("ffc270"))
	draw_string(font,at+Vector2(cap+9,1),title,0,-1,11,Color("ffebc1"))
