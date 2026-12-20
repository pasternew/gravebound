extends Node2D

const LETTERS := {
	"G": [30,51,48,48,55,51,51,51,30],
	"R": [62,51,51,51,62,54,51,51,49],
	"A": [12,12,30,18,51,63,51,51,51],
	"V": [51,51,51,51,51,18,30,12,12],
	"E": [63,48,48,48,62,48,48,48,63],
	"B": [62,51,51,51,62,51,51,51,62],
	"O": [30,51,51,51,51,51,51,51,30],
	"U": [51,51,51,51,51,51,51,51,30],
	"N": [49,57,57,61,45,47,39,39,35],
	"D": [60,54,51,51,51,51,51,54,60]
}
const GOLD := Color("e4ac67")
const IVORY := Color("fff2cb")
const BRONZE := Color("805040")
var elapsed := 0.0
var emblem_only := false

func _process(delta: float) -> void:
	if not visible:
		return
	elapsed += delta
	queue_redraw()

func _draw() -> void:
	if not emblem_only:
		draw_rect(Rect2(-320,-180,640,360), Color("080912"))
	for i in range(96,0,-1):
		draw_circle(Vector2(0,-16), i, Color(0.12,0.58,0.7,0.0025))
	for i in 60:
		var y := fposmod(i*73.0 - elapsed*(5 + i%13), 154.0)
		var x := i*167%310 - 155
		draw_rect(Rect2(x, round(y)-87,1,1), Color(GOLD, sin(y*PI/154.0)*0.68))
	var center := Vector2(0,-25)
	for radius in [24,28]:
		draw_arc(center,radius,0,TAU,64,BRONZE)
	for side in [-1,1]:
		for i in 5:
			var p := center + Vector2(side*6, i*4-7)
			var tip := p + Vector2(side*(39-i*6),-10+i*2)
			draw_colored_polygon([p,tip,tip+Vector2(-side*8,6),p+Vector2(0,3)],GOLD.lerp(BRONZE,i*0.17))
		draw_line(Vector2(side*7,48),Vector2(side*99,48),BRONZE)
		draw_line(Vector2(side*17,-39),Vector2(0,-35),IVORY,2)
	draw_colored_polygon([Vector2(0,-35),Vector2(4,-33),Vector2(0,10),Vector2(-4,-33)],IVORY)
	draw_colored_polygon([Vector2(0,-35),Vector2(4,-33),Vector2(0,10)],GOLD)
	draw_rect(Rect2(-1,-55,2,20),GOLD)
	for y in [-55,-35,48]:
		var p := Vector2(0,y)
		draw_colored_polygon([p+Vector2.UP*5,p+Vector2.RIGHT*4,p+Vector2.DOWN*5,p+Vector2.LEFT*4],GOLD)
		draw_circle(p,2,Color("3de0c7"))
	for i in 10:
		var rows: Array = LETTERS["GRAVEBOUND"[i]]
		for y in 9:
			for x in 6:
				if rows[y] & (32 >> x):
					var pos := Vector2(-117+i*24+x*3,14+y*3)
					draw_rect(Rect2(pos,Vector2(3,4)),BRONZE)
					draw_rect(Rect2(pos,Vector2(3,3)),IVORY.lerp(GOLD,y/8.0))
