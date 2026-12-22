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
var shown_xp := 0.0
var level_timer := 0.0
var prior_level := 0
var inspecting := false
var preferences: Node
var hero: Node
var last_display := []
var paused := false

func bind(vitals: Node) -> void:
	hero = vitals.get_parent()
	preferences = get_parent().get_parent().preferences
	prior_level = hero.level
	shown_xp = _xp()
	hero.progress_changed.connect(_progress)
	hero.outfit_changed.connect(queue_redraw)
	vitals.changed.connect(_sync.bind(vitals))
	_sync(vitals)

func _xp() -> float:
	return 1.0 if hero.level==100 else float(hero.xp)/hero.career.required(hero.level)

func _progress() -> void:
	if hero.level!=prior_level:
		level_timer = 1.2 if hero.level>prior_level and hero.enabled else 0.0
		prior_level = hero.level
		shown_xp = 0.0
	queue_redraw()

func _sync(vitals: Node) -> void:
	values = Vector3i(ceil(vitals.health),ceil(vitals.mana),ceil(vitals.stamina))
	target = Vector3(vitals.health/vitals.max_health,vitals.mana/vitals.max_mana,vitals.stamina/vitals.max_stamina)
	queue_redraw()

func _process(dt: float) -> void:
	if not hero or paused or get_tree().paused:
		return
	var combat: Node = hero.combat
	var reduced: bool = combat.field.effects.reduced
	var over := Rect2(7,8,188,65).has_point(get_local_mouse_position())
	if inspecting!=over:
		inspecting = over
		queue_redraw()
	var fraction := _xp()
	if shown_xp!=fraction or level_timer>0:
		shown_xp = fraction if reduced else move_toward(shown_xp,fraction,dt*2.7)
		level_timer = 0.0 if reduced else maxf(0,level_timer-dt)
		queue_redraw()
	var display := [combat.weapon.kind,combat.loadout[0].kind,combat.loadout[combat.secondary].kind,combat.auto,combat.field.safe,combat.field.effects.reduced,ceili(20*combat.cooldowns[combat.weapon.style]/combat.weapon.cooldown)]
	display.append(preferences.keys.get("blade",0))
	display.append(preferences.keys.get("ranged",0))
	if display!=last_display:
		last_display = display
		queue_redraw()
	if shown != target:
		shown = target if reduced else shown.move_toward(target,dt*1.6)
		queue_redraw()

func _badge(p: Vector2, width: float, height: float, c: Color) -> void:
	var points := PackedVector2Array()
	for k in [Vector2(-0.65,-1),Vector2(0.65,-1),Vector2(1,-0.65),Vector2(1,0.65),Vector2(0.65,1),Vector2(-0.65,1),Vector2(-1,0.65),Vector2(-1,-0.65)]:
		points.append(p+(k*Vector2(width,height)).round())
	draw_colored_polygon(points,c)

func _digits(value: int, center: Vector2, scale_px: int, color: Color) -> void:
	var text := str(value)
	for j in text.length():
		var bits: int = NUMBERS[int(text[j])]
		for k in 15:
			if bits & (1 << (14-k)):
				var pos := Vector2(4*j+k%3-2*text.length(),floori(k/3.0)-2)*scale_px
				draw_rect(Rect2(center+pos,Vector2.ONE*scale_px),color)

func _portrait() -> void:
	var center := Vector2(34,34)
	for s in [26,24,23,21,20]:
		_badge(center,s,s,{26:BASE,24:RIM,23:BASE,21:LIGHT,20:Color("292337")}[s])
	draw_circle(center,18,Color("48303f"))
	var portrait: Texture2D = hero.view.outfit_texture(hero.view.appearance,0,2)
	draw_texture_rect_region(portrait,Rect2(13,11,42,42),Rect2(20,9,24,24))
	for side in [-1,1]:
		_badge(center+Vector2(23*side,0),3,5,RIM)
		draw_rect(Rect2(center+Vector2(23*side-1,-2),Vector2(2,4)),LIGHT)
	if level_timer>0:
		var phase := 1-level_timer/1.2
		for i in 12:
			var radial := Vector2.from_angle(phase*0.5+i*TAU/12)
			var p := center+radial*(16+phase*13)
			draw_line(p.round(),(p+radial*5).round(),Color(LIGHT,1-phase),2)
	var plate := Vector2(34,56)
	var half := maxi(11,4*str(hero.level).length()+4)
	_badge(plate,half+2,10,BASE)
	_badge(plate,half,9,LIGHT)
	_badge(plate,half-1,8,Color("311d2b"))
	_digits(hero.level,plate-Vector2(0,1),2,Color("fff3b7"))

func _loadout() -> void:
	var combat: Node = hero.combat
	if combat.field.safe:
		return
	for slot in 2:
		var style: int = 0 if slot==0 else combat.secondary
		var selected: bool = style==combat.weapon.style
		var p := Vector2(581+34*slot,26)
		_badge(p,17,17,BASE)
		_badge(p,16,16,LIGHT if selected else RIM)
		_badge(p,14,14,Color("372337") if selected else BASE)
		preload("res://combat/arsenal.gd").icon(self,combat.loadout[style].kind,p,26)
		if selected:
			var ready: float = 1.0-combat.cooldowns[style]/combat.weapon.cooldown
			draw_rect(Rect2(p.x-10,40,round(20*ready),2),Color("68ffda"))
		var key: String = preferences.key_label("blade" if slot==0 else "ranged")
		if key=="Пробел":
			key = "Spc"
		var width := clampi(ceili(ThemeDB.fallback_font.get_string_size(key,0,-1,9).x),8,28)
		var at := p+Vector2(-16,7)
		draw_rect(Rect2(at,Vector2(width+2,11)),BASE)
		draw_string(ThemeDB.fallback_font,at+Vector2(1,9),key,HORIZONTAL_ALIGNMENT_CENTER,width,9,LIGHT)
	if combat.auto:
		draw_arc(Vector2(598,52),5,0,TAU,16,Color("83f7e9"))
		draw_circle(Vector2(598,52),2,LIGHT)
	if combat.field.effects.reduced:
		draw_line(Vector2(620,55),Vector2(628,48),LIGHT,2)

func _draw() -> void:
	if not hero:
		return
	for i in 3:
		var y := 15+12*i
		var length := 103-8*i
		var palette: Array = HUES[i]
		var width := roundi(shown[i]*length)
		draw_rect(Rect2(50,y-3,length+41,13),BASE)
		draw_rect(Rect2(52,y-2,length+37,11),RIM,false)
		draw_rect(Rect2(67,y,length+20,7),Color("241828"))
		if width > 0:
			draw_rect(Rect2(67,y,width,7),palette[0])
			draw_rect(Rect2(67,y+1,width,4),palette[1])
			draw_rect(Rect2(67,y+1,width,1),palette[2])
			for j in range(20,width,20):
				draw_rect(Rect2(67+j,y+1,1,5),Color(0,0,0,0.28))
			draw_rect(Rect2(66+width,y+1,1,5),palette[2])
		_digits(values[i],Vector2(length+78,y+3),1,Color("ffecca"))
		for s in [7,6,5]:
			var center := Vector2(60,y+3)
			draw_colored_polygon([center+Vector2.UP*s,center+Vector2.RIGHT*s,center+Vector2.DOWN*s,center+Vector2.LEFT*s],[BASE,RIM,BASE][s-5])
		for row in 6:
			for col in 7:
				if ICONS[i][row][col]=="x":
					draw_rect(Rect2(57+col,y+row,1,1),palette[2 if row<2 else 1])
	draw_rect(Rect2(46,50,109,6),BASE)
	draw_rect(Rect2(50,51,103,4),Color("412a49"))
	draw_rect(Rect2(51,52,round(shown_xp*100),2),Color("d9a1ff"))
	var nameplate: String = hero.hero_name
	if inspecting:
		nameplate = "Макс. уровень" if hero.level==100 else "Опыт  %d / %d"%[hero.xp,hero.career.required(hero.level)]
	var width := mini(138,ceili(ThemeDB.fallback_font.get_string_size(nameplate,0,-1,11).x))
	draw_rect(Rect2(46,56,width+14,16),Color(BASE,0.9))
	draw_string(ThemeDB.fallback_font,Vector2(52,68),nameplate,HORIZONTAL_ALIGNMENT_LEFT,width,11,LIGHT if not inspecting else Color("e6bfff"))
	_portrait()
	_loadout()
