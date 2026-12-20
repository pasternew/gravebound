extends Node2D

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
		for s in [-1,1]:
			var p := Vector2(s*35,-29)
			draw_circle(p,12+sin(clock*4+s),Color("ffb45422"))
			draw_circle(p,6+sin(clock*7+s),Color("ffa53755"))
	if not nearby:
		return
	var title := "Безмолвный погост" if expedition else ("Тренировка" if haven else "Убежище")
	var font := ThemeDB.fallback_font
	var width := roundi(font.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,11).x)
	var at := Vector2(-width/2+8,-62 if not training else -71)
	draw_rect(Rect2(at+Vector2(-24,-13),Vector2(width+30,19)),Color("100e1eef"))
	draw_rect(Rect2(at+Vector2(-21,-10),Vector2(15,13)),Color("764832"))
	draw_rect(Rect2(at+Vector2(-20,-9),Vector2(13,11)),Color("291b29"))
	draw_string(font,at+Vector2(-17,0),"E",HORIZONTAL_ALIGNMENT_LEFT,-1,10,Color("ffc270"))
	draw_string(font,at,title,HORIZONTAL_ALIGNMENT_LEFT,-1,11,Color("ffebc1"))
