extends Node2D

const BASE := Color("0d0e1e")
const RIM := Color("986347")
const LIGHT := Color("f6ce83")
const HUES := [
	[Color("741e45"), Color("d73651"), Color("ff8260")],
	[Color("253875"), Color("337cdb"), Color("80ddff")],
	[Color("116060"), Color("24b592"), Color("a6f594")]
]
const NUMBERS := [31599,11415,29671,29647,23497,31183,31215,29257,31727,31695]
const ICONS := [
	[".xx.xx.","xxxxxxx","xxxxxxx",".xxxxx.","..xxx..","...x..."],
	["...x...","..xxx..",".xxxxx.",".xxxxx.","..xxx..","...x..."],
	["...xxx.","..xxx..",".xxxxx.","...xx..","..xx...","..x...."]
]
var target := Vector3.ONE
var shown := Vector3.ONE
var values := Vector3i.ZERO
var help := ""
var paused := false

func bind(vitals: Node) -> void:
	vitals.changed.connect(_sync.bind(vitals))
	_sync(vitals)

func _sync(vitals: Node) -> void:
	values = Vector3i(ceil(vitals.health),ceil(vitals.mana),ceil(vitals.stamina))
	target = Vector3(vitals.health/vitals.max_health,vitals.mana/vitals.max_mana,vitals.stamina/vitals.max_stamina)
	queue_redraw()

func _process(dt: float) -> void:
	if shown != target:
		shown = shown.move_toward(target,dt*1.6)
		queue_redraw()

func set_help(next: String) -> void:
	if next != help:
		help = next
		queue_redraw()

func _draw() -> void:
	for i in 3:
		var y := 16+11*i
		var length := 100-10*i
		var palette: Array = HUES[i]
		var width := roundi(shown[i]*length)
		draw_rect(Rect2(18,y-2,length+28,11),BASE)
		draw_rect(Rect2(21,y-1,length+23,9),Color("55404b"),false)
		draw_rect(Rect2(24,y,length+19,7),Color("241828"))
		if width > 0:
			draw_rect(Rect2(24,y,width,7),palette[0])
			draw_rect(Rect2(24,y+1,width,4),palette[1])
			draw_rect(Rect2(24,y+1,width,1),palette[2])
			for j in range(10,width,10):
				draw_rect(Rect2(24+j,y+1,1,5),Color(0,0,0,0.28))
			draw_rect(Rect2(23+width,y+1,1,5),palette[2])
		var text := str(values[i])
		for j in text.length():
			var bits: int = NUMBERS[int(text[j])]
			for k in 15:
				if bits & (1 << (14-k)):
					draw_rect(Rect2(26+length+(3-text.length()+j)*4+k%3,y+1+floori(k/3.0),1,1),Color("ffecca"))
		for s in [7,6,5]:
			var center := Vector2(17,y+3)
			draw_colored_polygon([center+Vector2.UP*s,center+Vector2.RIGHT*s,center+Vector2.DOWN*s,center+Vector2.LEFT*s],[BASE,RIM,BASE][s-5])
		for row in 6:
			for col in 7:
				if ICONS[i][row][col]=="x":
					draw_rect(Rect2(14+col,y+row,1,1),palette[2 if row<2 else 1])
	if not help.is_empty():
		_caption(help,332)
	if paused:
		draw_rect(Rect2(0,0,640,360),Color("060813b9"))
		_caption("ПАУЗА    ·    Esc   Продолжить",180)

func _caption(text: String,y: int) -> void:
	var font := ThemeDB.fallback_font
	var w := ceili(font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,12).x)
	var left := 320-floori(w*0.5)
	draw_rect(Rect2(left-14,y-14,w+28,27),Color("0c0c1bef"))
	for side in [-1,1]:
		draw_line(Vector2(left-10,y+side*12),Vector2(left+w+10,y+side*12),RIM)
		draw_rect(Rect2(320+side*(floori(w*0.5)+13)-1,y-2,3,3),LIGHT)
	draw_string(font,Vector2(left,y+4),text,HORIZONTAL_ALIGNMENT_LEFT,-1,12,Color("ffe6af"))
