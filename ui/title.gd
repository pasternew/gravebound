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
var saved := false

func setup(parent: Node) -> void:
	game = parent
	logo.position = Vector2(158,90)
	logo.emblem_only = true
	add_child(logo)
	hide()

func open(next := 0) -> void:
	saved = false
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
		4: return ["Сохранить сейчас","Назад"] if game.profile.enabled else ["Назад"]
		5: return ["Отмена","Восстановить"]
		6: return ["Остаться","Выйти без записи"]
	if game.started:
		return ["Продолжить","Управление","Настройки","Сохранение","Выйти"]
	if game.profile.manual_at and game.profile.enabled:
		return ["Продолжить","Управление","Настройки","Восстановить","Выйти"]
	return HOME

func area(i: int) -> Rect2:
	match page:
		1: return Rect2(237,299,166,32)
		2: return Rect2(188,109+39*i,264,34)
		3: return Rect2(218,175+39*i,204,34)
		4,5,6: return Rect2(218,198+39*i,204,34)
	if rows().size()==5:
		return Rect2(61,160+35*i,194,32)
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
			elif rows().size()==5:
				open([0,1,2,4 if game.started else 5,3][i])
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
				if game.profile.enabled and game.profile.dirty and not game.profile.save():
					open(6)
					return
				get_tree().quit()
			else:
				open()
		4:
			if i==0 and game.profile.enabled:
				saved = game.profile.save(true)
				if saved:
					active = 1
			else:
				open()
		5:
			if i==0:
				open()
			elif game.profile.load_manual():
				game.play()
		6:
			if i==0:
				open()
			else:
				game.profile.enabled = false
				get_tree().quit()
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

func _stamp(seconds: int) -> String:
	if seconds<=0 or seconds>253402300799:
		return "нет даты"
	var local := Time.get_datetime_dict_from_unix_time(seconds+Time.get_time_zone_from_system().bias*60)
	return "%02d.%02d.%04d   %02d:%02d" % [local.day,local.month,local.year,local.hour,local.minute]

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
	elif page==4:
		var profile = game.profile
		middle("Прогресс сохранён" if saved else "Сохранение",320,87,16,JADE if saved else GOLD,300)
		for i in 2:
			var y := 115+21*i
			gem(183,y-4,3,JADE if i else GOLD)
			label(["Последняя запись","Ручная копия"][i],194,y,12,CREAM)
			middle(_stamp([profile.saved_at,profile.manual_at][i]),395,y,11,JADE,145)
		if not profile.enabled:
			middle("Исходные файлы оставлены без изменений.",320,168,12,RED,306)
		elif game.world.arena.safe:
			middle("После загрузки вы вернётесь на это место.",320,165,12,CREAM,306)
			middle("Автосохранение не заменяет ручную копию.",320,182,11,DIM,306)
		else:
			middle("Загрузка вернёт в поселение без даров.",320,165,12,CREAM,306)
			middle("Потеряете половину незащищённых материалов.",320,182,11,RED,306)
	elif page==5:
		middle("Вернуть ручную копию?",320,90,16,GOLD,300)
		middle(_stamp(game.profile.manual_at),320,121,13,JADE,300)
		middle("Поздние изменения будут отменены.",320,152,12,CREAM,300)
		middle("Продолжите игру с момента записи.",320,173,12,DIM,300)
	elif page==6:
		middle("Не удалось сохранить",320,95,16,RED,300)
		middle("При выходе последние изменения",320,132,12,CREAM,300)
		middle("будут потеряны.",320,152,12,CREAM,300)
	if game.profile.warning:
		var tint := JADE if game.profile.warning.begins_with("Загружена") else RED
		frame(Rect2(143,333,354,25),TRIM)
		middle(game.profile.warning,320,350,12,tint,344)
	for i in rows().size():
		var txt: String = rows()[i]
		if page==0 and i==0 and (game.started or game.profile.sequence>0):
			txt = "Продолжить"
		if page==2 and i<3:
			var value: String = [str(volume*10)+" %","Полный" if get_window().mode==Window.MODE_FULLSCREEN else "Окно","Снижены" if game.world.arena.effects.reduced else "Полные"][i]
			txt += "   ‹  "+value+"  ›"
		button(txt,area(i),active==i)
