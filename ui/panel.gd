extends Node2D

const INK := Color("0d0b19")
const BASE := Color("1d192b")
const TRIM := Color("895040")
const GOLD := Color("f6c575")
const CREAM := Color("ffedce")
const DIM := Color("ba9e99")
const JADE := Color("79e6c6")
const RED := Color("ff7566")

func label(txt: String, x: int, y: int, size := 11, color := CREAM, width := -1, align := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	draw_string(ThemeDB.fallback_font,Vector2(x,y),txt,align,width,size,color)

func middle(txt: String, x: int, y: int, size := 11, color := CREAM, w := 144) -> void:
	label(txt,x-w/2,y,size,color,w,HORIZONTAL_ALIGNMENT_CENTER)

func gem(x: int,y: int,r: int,c: Color) -> void:
	var p := Vector2(x,y)
	draw_colored_polygon([p+Vector2.UP*r,p+Vector2.RIGHT*r,p+Vector2.DOWN*r,p+Vector2.LEFT*r],c)
	draw_rect(Rect2(x-1,y-1,2,2),CREAM)

func frame(rect: Rect2, tint := TRIM, bg := BASE) -> void:
	draw_rect(rect,INK)
	draw_rect(rect.grow(-2),tint,false)
	draw_rect(rect.grow(-4),bg)
	draw_line(rect.position+Vector2(5,4),rect.position+Vector2(rect.size.x-5,4),Color(tint,0.5))

func button(txt: String, rect: Rect2, hot: bool) -> void:
	frame(rect,GOLD if hot else TRIM,Color("68302e") if hot else Color("33212f"))
	var c := rect.get_center()
	middle(txt,c.x,c.y+4,12,CREAM if hot else GOLD,rect.size.x-6)
	if hot:
		for side in [-1,1]:
			gem(c.x+side*(rect.size.x/2-3),c.y,4,GOLD)

func shortcut(code: String) -> String:
	return get_tree().current_scene.preferences.key_label("menu_"+code)
