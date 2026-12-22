extends "res://ui/panel.gd"

const BG := preload("res://art/twilight.png")
const HERO := preload("res://art/warden.png")
const HOME := ["Играть","Управление","Настройки","Выйти"]
const SETTINGS := ["Громкость","Экран","Эффекты","Назад"]
const TIPS := [
	["WASD  /  ↑↓←→","Движение"],["Shift  /  Пробел","Бег  /  перекат"],["ЛКМ  /  ПКМ","Удар  /  особый приём"],["Ctrl","Блок и парирование"],
	["V  /  держать ЛКМ","Тяжёлый  /  заряд"],["1  /  2  /  X","Ближнее  /  дальнее  /  смена"],["T  /  Z","Автобой  /  масштаб"],["E","Разговор, ворота и сундук"],
	["M  /  J","Поселение  /  задания"],
	["Tab  /  3–6","Рюкзак  /  зелья"],["B в рюкзаке","Кузница"],["P  /  K","Герой и оружие  /  навыки"],["Q  R  F  C","Активные умения"],["Enter  /  Esc","Чат  /  пауза"]
]
var page := 0
var active := 0
var time := 0.0
var logo := preload("res://ui/crest.gd").new()
var game: Node
var volume := 10

func setup(parent: Node) -> void:
	game = parent
	logo.position = Vector2(158,90)
	logo.emblem_only = true
	add_child(logo)
	hide()

func open(next := 0) -> void:
	show()
	page = next
	active = 0
	logo.visible = page==0
	queue_redraw()

func rows() -> Array:
	match page:
		1: return ["Назад"]
		2: return SETTINGS
		3: return ["Остаться","Выйти"]
	return HOME

func area(i: int) -> Rect2:
	match page:
		1: return Rect2(237,299,166,32)
		2: return Rect2(188,109+39*i,264,34)
		3: return Rect2(218,175+39*i,204,34)
	return Rect2(61,166+39*i,194,34)

func back() -> void:
	if page:
		open()
	elif game.started:
		game.play()

func choose(i: int, step := 1) -> void:
	match page:
		0:
			if i==0:
				game.play()
			else:
				open(i)
		1: open()
		2:
			match i:
				0:
					volume = posmod(volume+step,11)
					AudioServer.set_bus_volume_db(0,linear_to_db(maxf(0.001,volume/10.0)))
					AudioServer.set_bus_mute(0,volume==0)
				1:
					var window := get_window()
					window.mode = Window.MODE_WINDOWED if window.mode==Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN
				2:
					var fx: Node = game.world.arena.effects
					fx.reduced = not fx.reduced
				3: open()
		3:
			if i==1:
				if game.profile.enabled:
					game.profile.save()
				get_tree().quit()
			else:
				open()
	queue_redraw()

func handle(event: InputEvent) -> void:
	if event is InputEventMouse:
		for i in rows().size():
			if area(i).has_point(event.position):
				active = i
				if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
					choose(i,-1 if event.position.x<320 else 1)
				return
	if event.is_action_pressed("ui_down"):
		active = (active+1)%rows().size()
	elif event.is_action_pressed("ui_up"):
		active = posmod(active-1,rows().size())
	elif event.is_action_pressed("ui_accept"):
		choose(active)
	elif page==2 and active!=3:
		if event.is_action_pressed("ui_left"):
			choose(active,-1)
		elif event.is_action_pressed("ui_right"):
			choose(active)

func _process(dt: float) -> void:
	if visible:
		time += dt
		queue_redraw()

func _draw() -> void:
	draw_texture(BG,Vector2.ZERO)
	draw_texture_rect_region(HERO,Rect2(374,196,128,128),Rect2(384,64*(int(time*6)%8),64,64))
	for i in 26:
		draw_circle(Vector2(512,272),i+sin(time*5)*2+3,Color("ff742708"))
	for j in 59:
		var y := fposmod(j*33-time*(5+j%15),343)
		var x := 274+j*81%361+sin(j+time)*6
		draw_rect(Rect2(round(x),round(y),2,1),Color(GOLD,0.5+0.45*sin(j+time*2)))
	if page!=0:
		draw_rect(Rect2(0,0,640,360),Color("0c091589"))
		frame(Rect2(139,22,362,316) if page==1 else Rect2(156,55,328,236),GOLD)
	if page==1:
		middle("Управление",320,52,16,GOLD)
		for j in TIPS.size():
			label(TIPS[j][0],166,76+j*16,12,JADE)
			label(TIPS[j][1],288,76+j*16,12,CREAM)
	elif page==2:
		middle("Настройки",320,92,16,GOLD)
	elif page==3:
		middle("Выйти из игры?",320,99,16,GOLD)
		middle("Следующий вход — в убежище.",320,127,12,CREAM,308)
		middle("Временные дары исчезнут.",320,144,12,CREAM,308)
	if game.profile.warning:
		middle(game.profile.warning,320,345,12,RED,500)
	for i in rows().size():
		var txt: String = rows()[i]
		if page==0 and i==0 and (game.started or game.profile.sequence>0):
			txt = "Продолжить"
		if page==2 and i<3:
			var value: String = [str(volume*10)+" %","Полный" if get_window().mode==Window.MODE_FULLSCREEN else "Окно","Снижены" if game.world.arena.effects.reduced else "Полные"][i]
			txt += "   ‹  "+value+"  ›"
		button(txt,area(i),active==i)
