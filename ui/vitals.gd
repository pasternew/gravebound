extends "res://ui/hud_art.gd"

const Arsenal = preload("res://combat/arsenal.gd")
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
var damage_hold := 0.0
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
	vitals.damaged.connect(_damaged)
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

func _damaged(_amount: float) -> void:
	damage_hold = 0.18

func _sync(vitals: Node) -> void:
	values = Vector3i(ceil(vitals.health),ceil(vitals.mana),ceil(vitals.stamina))
	target = Vector3(vitals.health/vitals.max_health,vitals.mana/vitals.max_mana,vitals.stamina/vitals.max_stamina)
	queue_redraw()

func _process(dt: float) -> void:
	if not hero or paused or get_tree().paused:
		return
	var combat: Node = hero.combat
	var reduced: bool = combat.field.effects.reduced
	var over := Rect2(7,8,177,57).has_point(get_local_mouse_position())
	if inspecting!=over:
		inspecting = over
		queue_redraw()
	var fraction := _xp()
	if shown_xp!=fraction or level_timer>0:
		shown_xp = fraction if reduced else move_toward(shown_xp,fraction,dt*2.7)
		level_timer = 0.0 if reduced else maxf(0,level_timer-dt)
		queue_redraw()
	var display := [combat.weapon.kind,combat.loadout[0].kind,combat.loadout[combat.secondary].kind,combat.auto,combat.field.safe,combat.field.effects.reduced,_remaining(0),_remaining(combat.secondary)]
	display.append(preferences.keys.get("blade",0))
	display.append(preferences.keys.get("ranged",0))
	if display!=last_display:
		last_display = display
		queue_redraw()
	if damage_hold>0:
		damage_hold = 0.0 if reduced or target.x>=shown.x else maxf(0,damage_hold-dt)
	if shown != target:
		# Health drops immediately. Only its pale damage trail lingers.
		shown.x = target.x if reduced else move_toward(shown.x,target.x,0 if damage_hold>0 else dt*1.25)
		shown.y = target.y if reduced else move_toward(shown.y,target.y,dt*1.8)
		shown.z = target.z if reduced else move_toward(shown.z,target.z,dt*1.8)
		queue_redraw()

func _remaining(style: int) -> int:
	var combat: Node = hero.combat
	if combat.cooldowns[style]<=0:
		return 0
	var duration: float = combat.loadout[style].cooldown*(1-hero.bonus("cdr")*0.01)
	return ceili(60*clampf(combat.cooldowns[style]/maxf(0.01,duration),0,1))

func _digits(value: int, center: Vector2, scale_px: int, color: Color) -> void:
	var text := str(value)
	for j in text.length():
		var bits: int = NUMBERS[int(text[j])]
		for k in 15:
			if bits & (1 << (14-k)):
				var pos := Vector2(4*j+k%3-2*text.length(),floori(k/3.0)-2)*scale_px
				draw_rect(Rect2(center+pos,Vector2.ONE*scale_px),color)

func _portrait() -> void:
	var rect := Rect2(7,7,46,46)
	var center := rect.get_center()
	cut_plate(rect,11,SHADOW)
	cut_plate(rect.grow(-2),10,BRASS)
	cut_plate(rect.grow(-3),9,INK)
	cut_plate(rect.grow(-5),8,Color("403044"))
	draw_circle(center,16,Color("66404a"))
	draw_rect(Rect2(21,9,18,1),GOLD)
	for side in [-1,1]:
		var x: int = 30+side*21
		draw_rect(Rect2(x-1,23,2,14),GOLD)
		gem(x,30,4,BRASS)
	# Integer 2× portrait zoom keeps clothing and face pixels on the same grid.
	var portrait: Texture2D = hero.view.outfit_texture(hero.view.appearance,0,2)
	draw_texture_rect_region(portrait,Rect2(12,10,36,36),Rect2(23,11,18,18))
	var half := maxi(10,4*str(hero.level).length()+4)
	var plate := Rect2(30-half,41,half*2,17)
	cut_plate(plate.grow(1),5,SHADOW)
	cut_plate(plate,4,GOLD)
	cut_plate(plate.grow(-1),4,Color("342032"))
	_digits(hero.level,Vector2(31,49),2,CREAM)
	if level_timer>0:
		var phase := 1-level_timer/1.2
		for i in 8:
			var p := Vector2(30,30)+Vector2.from_angle(i*TAU/8)*(18+phase*12)
			p = p.round()
			var light := Color(GOLD,1-phase)
			draw_rect(Rect2(p-Vector2(0,3),Vector2(1,7)),light)
			draw_rect(Rect2(p-Vector2(2,0),Vector2(5,1)),light)

func _loadout() -> void:
	var combat: Node = hero.combat
	if combat.field.safe:
		return
	for slot in 2:
		var style: int = 0 if slot==0 else combat.secondary
		var selected: bool = style==combat.weapon.style
		var p := Vector2(578+37*slot,24)
		bezel(Rect2(p-Vector2(17,17),Vector2(34,34)),GOLD if selected else BRASS,Color("432939") if selected else INK)
		Arsenal.icon(self,combat.loadout[style].kind,p,26)
		var remaining := _remaining(style)
		if remaining>0:
			draw_circle(p,14,Color("0d0b1966"))
			cooldown_ring(p,1-remaining/60.0,JADE)
		elif selected:
			draw_rect(Rect2(p.x-8,39,16,2),JADE)
		keycap(preferences.key_label("blade" if slot==0 else "ranged"),p.x-17,31,GOLD)
	if combat.auto:
		cut_plate(Rect2(550,45,46,14),3,INK)
		middle("АВТО",573,55,9,JADE,40)
	if combat.field.effects.reduced:
		cut_plate(Rect2(598,45,34,14),3,INK)
		middle("FX−",615,55,9,GOLD,32)

func _resource(i: int) -> void:
	var palette: Array = HUES[i]
	var y := 11+11*i
	var h := 8 if i==0 else 6
	var length := 92
	var fill := roundi(minf(shown[i],target[i])*length)
	var trail := roundi(shown[i]*length)
	draw_rect(Rect2(65,y,length,h),Color("392639"))
	if trail>fill:
		draw_rect(Rect2(65+fill,y,trail-fill,h),Color("ffd58e") if i==0 else palette[2].darkened(0.4))
	if fill>0:
		draw_rect(Rect2(65,y,fill,h),palette[0])
		draw_rect(Rect2(65,y+1,fill,h-3),palette[1])
		draw_rect(Rect2(65,y+1,fill,1),palette[2])
		draw_rect(Rect2(64+fill,y+1,1,h-2),palette[2])
	for j in [23,46,69]:
		draw_rect(Rect2(65+j,y,1,2),INK)
		draw_rect(Rect2(65+j,y+h-2,1,2),INK)
	_digits(values[i],Vector2(169,y+h/2),1,CREAM)
	for row in 6:
		for col in 7:
			if ICONS[i][row][col]=="x":
				draw_rect(Rect2(55+col,y+h/2-3+row,1,1),palette[2 if row<2 else 1])

func _draw() -> void:
	if not hero:
		return
	cut_plate(Rect2(31,7,150,40),6,Color("0b0b18f5"))
	draw_rect(Rect2(37,8,138,1),BRASS)
	for i in 3:
		_resource(i)
	draw_rect(Rect2(55,42,119,2),Color("4a3658"))
	draw_rect(Rect2(55,42,round(shown_xp*119),2),Color("daabff"))
	var nameplate: String = hero.hero_name
	if inspecting:
		nameplate = "Макс. уровень" if hero.level==100 else "Опыт  %d / %d"%[hero.xp,hero.career.required(hero.level)]
	var width := mini(138,ceili(ThemeDB.fallback_font.get_string_size(nameplate,0,-1,11).x))
	cut_plate(Rect2(34,46,width+25,15),4,Color("0b0b18ea"))
	label(nameplate,50,57,11,GOLD if not inspecting else Color("e6bfff"),width)
	_portrait()
	_loadout()
