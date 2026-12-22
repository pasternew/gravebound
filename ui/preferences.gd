extends "res://ui/panel.gd"

signal closed

const FILE := "user://preferences.json"
const BG := preload("res://art/twilight.png")
const TABS := ["Настройки","Управление"]
const OPTIONS := ["Общая громкость","Музыка","Звуки игры","Режим экрана","Вертикальная синхронизация","Лимит кадров","Вспышки и тряска","Мини-карта"]
const DEFAULTS := [10,10,10,0,1,0,0,1]
const FPS := [0,30,60,90,120,144,165,240]
const EFFECTS := "Gravebound FX"
const MUSIC := "Gravebound Music"
const ROWS := 8
const EXIT := Rect2(402,299,137,32)
const RESET := Rect2(101,299,137,32)
const PREV := Rect2(250,299,36,32)
const NEXT := Rect2(354,299,36,32)
const COMMANDS := {
	"move_up":"Вперёд","move_left":"Влево","move_down":"Назад","move_right":"Вправо",
	"sprint":"Бег","roll":"Перекат","guard":"Блок и парирование","zoom_view":"Масштаб",
	"strike":"Удар / удерживать для заряда","special":"Особая атака","heavy":"Тяжёлый удар","auto_aim":"Автобой",
	"blade":"Ближнее оружие","ranged":"Дальнее оружие","swap_ranged":"Сменить оружие","reduce_fx":"Ослабить эффекты",
	"spell_0":"Умение I","spell_1":"Умение II","spell_2":"Умение III","spell_3":"Умение IV",
	"quick_0":"Быстрый слот 1","quick_1":"Быстрый слот 2","quick_2":"Быстрый слот 3","quick_3":"Быстрый слот 4",
	"interact":"Разговор, ворота и сундук","inventory":"Рюкзак","growth":"Герой и оружие","skills":"Дерево навыков",
	"settlement":"Карта поселения","contracts":"Журнал заданий","chat":"Чат","pause":"Пауза"
}
const EDITABLE := 24
const MOUSE := {"strike":"ЛКМ","special":"ПКМ"}
const FIXED := {"interact":"E","inventory":"Tab","growth":"P","skills":"K","settlement":"M","contracts":"J","chat":"Enter","pause":"Esc"}
const ARROWS := {"move_up":"↑","move_down":"↓","move_left":"←","move_right":"→"}
const LOCKED := [KEY_ESCAPE,KEY_ENTER,KEY_KP_ENTER,KEY_TAB,KEY_UP,KEY_DOWN,KEY_LEFT,KEY_RIGHT,KEY_E,KEY_P,KEY_K,KEY_M,KEY_J,KEY_ALT,KEY_META,KEY_F4]
const DETAILS := [
	"Все звуки игры","Музыка во время боя с боссом","Удары, заклинания и звуки меню",
	"Оконный или полноэкранный режим","Синхронизация кадров с частотой монитора",
	"Максимальная частота кадров в секунду","Слабые эффекты отключают тряску и остановку при ударе",
	"Показывать мини-карту во время игры"
]
# InputMap belongs to the engine and outlives scene changes.
static var initial_keys := {}
var game: Node
var tab := 0
var selected := 0
var capturing := false
var confirm_reset := false
var path := ""
var options := DEFAULTS.duplicate()
var volume: int:
	get: return options[0]
var minimap: bool:
	get: return options[7]==1
var keys := {}
var note := ""
var hover := Vector2(-1,-1)
var warning := false

func setup(parent: Node) -> void:
	game = parent
	hide()
	var arena: Node = game.world.arena
	for bus in [EFFECTS,MUSIC]:
		if AudioServer.get_bus_index(bus)<0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count-1,bus)
	for player in arena.sound.voices:
		player.bus = EFFECTS
	arena.sound.menu.bus = EFFECTS
	game.world.player.combat.forms.voice.bus = EFFECTS
	game.world.run.music.bus = MUSIC
	for action in COMMANDS.keys().slice(0,EDITABLE):
		keys[action] = 0
		for e in InputMap.action_get_events(action):
			if e is InputEventKey and not e.physical_keycode in [KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN]:
				keys[action] = int(e.physical_keycode)
				break
	if initial_keys.is_empty():
		initial_keys = keys.duplicate()
	if not get_tree().get_script():
		path = FILE
		load_settings()
	else:
		options[3] = int(get_window().mode==Window.MODE_FULLSCREEN)

func _key_name(code: int) -> String:
	if code==0:
		return ""
	if code==KEY_SPACE:
		return "Пробел"
	return OS.get_keycode_string(code)

func key_label(action: String) -> String:
	if action in FIXED:
		return FIXED[action]
	var code: int = keys.get(action,0)
	return _key_name(code) if code else MOUSE.get(action,"")

func _bind(action: String, code: int) -> void:
	if keys[action]==code:
		return
	for e in InputMap.action_get_events(action):
		if e is InputEventKey and e.physical_keycode==keys[action]:
			InputMap.action_erase_event(action,e)
	if code:
		var e := InputEventKey.new()
		e.physical_keycode = code
		InputMap.action_add_event(action,e)
	keys[action] = code

func _allowed(code: int) -> bool:
	return code not in LOCKED and ((code>=KEY_A and code<=KEY_Z) or (code>=KEY_0 and code<=KEY_9) or (code>=KEY_F1 and code<=KEY_F12) or code in [KEY_SPACE,KEY_SHIFT,KEY_CTRL,KEY_COMMA,KEY_PERIOD,KEY_SLASH,KEY_MINUS,KEY_EQUAL])

func load_settings() -> bool:
	if not path or not FileAccess.file_exists(path):
		return false
	var f := FileAccess.open(path,FileAccess.READ)
	if not f or f.get_length()>8192:
		return false
	var data = JSON.parse_string(f.get_as_text())
	if not data is Dictionary or data.get("version")!=1 or not data.get("keys") is Dictionary or not data.get("options") is Array:
		return false
	var values: Array = data.options
	if values.size()!=DEFAULTS.size():
		return false
	for i in values.size():
		var v = values[i]
		var maximum := 10 if i<3 else (FPS.size()-1 if i==5 else 1)
		if not v is float or v<0 or v>maximum or int(v)!=v:
			return false
		values[i] = int(v)
	var fresh := initial_keys.duplicate()
	var seen := {}
	for action in fresh:
		var code = data["keys"].get(action,0)
		if not code is float or code<0 or code>KEY_SPECIAL+65535 or int(code)!=code:
			return false
		if not code and action in MOUSE:
			fresh[action] = 0
			continue
		if not _allowed(int(code)) or seen.has(int(code)):
			return false
		seen[int(code)] = true
		fresh[action] = int(code)
	for action in fresh:
		_bind(action,fresh[action])
	options = values
	for i in options.size():
		_apply(i)
	return true

func save_settings() -> bool:
	if not path:
		return true
	var tmp := path+".tmp"
	var f := FileAccess.open(tmp,FileAccess.WRITE)
	if not f:
		return false
	var payload := JSON.stringify({"version":1,"options":options,"keys":keys})
	f.store_string(payload)
	f.close()
	return FileAccess.get_file_as_string(tmp)==payload and DirAccess.rename_absolute(tmp,path)==OK

func _apply(i: int) -> void:
	var value: int = options[i]
	match i:
		0,1,2:
			var bus := AudioServer.get_bus_index(["Master",MUSIC,EFFECTS][i])
			AudioServer.set_bus_volume_db(bus,linear_to_db(maxf(0.001,value*0.1)))
			AudioServer.set_bus_mute(bus,value==0)
		3:
			get_window().mode = Window.MODE_FULLSCREEN if value else Window.MODE_WINDOWED
		4:
			DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if value else DisplayServer.VSYNC_DISABLED)
		5: Engine.max_fps = FPS[value]
		6:
			game.world.arena.effects.reduced = value==1
			game.world.arena.freeze = 0
			game.world.arena.shake = 0
		7:
			game.pockets.queue_redraw()
			game.hud.queue_redraw()

func _process(_dt: float) -> void:
	if game and options[6]!=int(game.world.arena.effects.reduced):
		options[6] = int(game.world.arena.effects.reduced)
		warning = not save_settings()

func open(next := 0) -> void:
	tab = next
	selected = 0
	capturing = false
	confirm_reset = false
	note = ""
	hover = Vector2(-1,-1)
	show()
	queue_redraw()

func back() -> void:
	if capturing or confirm_reset:
		capturing = false
		confirm_reset = false
		note = ""
		queue_redraw()
	else:
		hide()
		closed.emit()

func row_rect(i: int) -> Rect2:
	return Rect2(101,68+26*(i%ROWS),438,26)

func tab_rect(i: int) -> Rect2:
	return Rect2(101+i*221,26,217,34)

func _changed() -> void:
	game.world.arena.sound.play(&"menu")
	warning = not save_settings()
	queue_redraw()

func _choose(step: int) -> void:
	note = ""
	confirm_reset = false
	if tab==1:
		capturing = selected<EDITABLE
		if not capturing:
			note = "Клавиши меню и взаимодействия закреплены"
	else:
		if selected<3:
			options[selected] = clampi(options[selected]+step,0,10)
		elif selected==5:
			options[5] = posmod(options[5]+step,FPS.size())
		else:
			options[selected] = 1-options[selected]
		_apply(selected)
		_changed()
	queue_redraw()

func _capture(code: int) -> void:
	var action: String = COMMANDS.keys()[selected]
	if code==KEY_DELETE and action in MOUSE:
		_bind(action,0)
		capturing = false
		note = ""
		_changed()
	elif not _allowed(code):
		note = "Выберите свободную букву, цифру или функциональную клавишу"
	elif code in keys.values() and keys[action]!=code:
		note = "Уже назначено • "+COMMANDS[keys.find_key(code)]
	else:
		_bind(action,code)
		capturing = false
		note = ""
		_changed()
	queue_redraw()

func _reset() -> void:
	if not confirm_reset:
		confirm_reset = true
		note = "Нажмите ещё раз для сброса этой вкладки"
	else:
		confirm_reset = false
		note = ""
		if tab==1:
			for action in initial_keys:
				_bind(action,initial_keys[action])
		else:
			options = DEFAULTS.duplicate()
			for i in options.size():
				_apply(i)
		_changed()
	queue_redraw()

func _move(delta: int) -> void:
	selected = posmod(selected+delta,COMMANDS.size() if tab else ROWS)
	confirm_reset = false
	note = ""
	queue_redraw()

func handle(event: InputEvent) -> void:
	if event.is_echo():
		return
	if event.is_action_pressed("pause"):
		return
	if event.is_action_pressed("ui_cancel") or (event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_RIGHT):
		back()
		return
	if capturing:
		if event is InputEventKey and event.pressed:
			_capture(event.physical_keycode)
		elif event is InputEventMouseButton and event.pressed:
			back()
		return
	if event is InputEventMouse:
		hover = event.position
		queue_redraw()
		if event is InputEventMouseMotion:
			if not confirm_reset:
				for i in ROWS:
					if row_rect(i).has_point(hover):
						selected = selected/ROWS*ROWS+i
			return
		if not event is InputEventMouseButton or not event.pressed:
			return
		if event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			_move(-1 if event.button_index==MOUSE_BUTTON_WHEEL_UP else 1)
		elif event.button_index==MOUSE_BUTTON_LEFT:
			if EXIT.has_point(hover):
				back()
			elif RESET.has_point(hover):
				_reset()
			elif tab==1 and (PREV.has_point(hover) or NEXT.has_point(hover)):
				_move(-ROWS if PREV.has_point(hover) else ROWS)
			else:
				for i in 2:
					if tab_rect(i).has_point(hover):
						open(i)
						return
				for i in ROWS:
					if row_rect(i).has_point(hover):
						selected = selected/ROWS*ROWS+i
						_choose(-1 if hover.x<443 else 1)
						return
		return
	if not event.is_pressed():
		return
	hover = Vector2(-1,-1)
	if (event is InputEventKey and event.physical_keycode==KEY_TAB) or (event is InputEventJoypadButton and event.button_index in [JOY_BUTTON_LEFT_SHOULDER,JOY_BUTTON_RIGHT_SHOULDER]):
		open(1-tab)
	elif event.is_action_pressed("ui_down"):
		_move(1)
	elif event.is_action_pressed("ui_up"):
		_move(-1)
	elif event.is_action_pressed("ui_left") or event.is_action_pressed("ui_right"):
		var direction := -1 if event.is_action_pressed("ui_left") else 1
		if tab:
			_move(direction*ROWS)
		else:
			_choose(direction)
	elif event.is_action_pressed("ui_accept"):
		if event is InputEventJoypadButton and tab:
			note = "Для назначения нажмите Enter на клавиатуре"
			queue_redraw()
		else:
			_choose(1)
	elif (event is InputEventKey and event.physical_keycode==KEY_DELETE) or (event is InputEventJoypadButton and event.button_index==JOY_BUTTON_X):
		_reset()

func _value(i: int) -> String:
	var v: int = options[i]
	match i:
		0,1,2: return str(v*10)+" %"
		3: return "Полный" if v else "Окно"
		5: return str(FPS[v]) if v else "Без лимита"
		6: return "Снижены" if v else "Полные"
	return "Вкл." if v else "Выкл."

func _draw() -> void:
	draw_texture(BG,Vector2.ZERO)
	draw_rect(Rect2(0,0,640,360),Color("0c09159a"))
	frame(Rect2(85,12,470,333),GOLD)
	for i in 2:
		button(TABS[i],tab_rect(i),tab==i)
	frame(Rect2(97,64,446,216),TRIM,Color("14101f"))
	var start := selected/ROWS*ROWS
	for i in ROWS:
		var index := start+i
		var r := row_rect(i)
		var y := int(r.position.y)+17
		var hot := index==selected
		if hot:
			draw_rect(r,Color("493041"))
			gem(111,y-4,4,GOLD)
		elif i%2:
			draw_rect(r,Color("211a2d"))
		if tab:
			var action: String = COMMANDS.keys()[index]
			label(COMMANDS[action],124,y,12,GOLD if hot else CREAM)
			var key := key_label(action)
			if action in MOUSE and keys[action]:
				key = MOUSE[action]+"  /  "+key
			if action in ARROWS:
				key += "  /  "+ARROWS[action]
			if capturing and hot:
				key = "Новая клавиша…"
			middle(key,447,y,12,DIM if index>=EDITABLE else (GOLD if capturing and hot else JADE),161)
		else:
			label(OPTIONS[i],124,y,12,GOLD if hot else CREAM)
			middle("‹",372,y,14,GOLD if hot else DIM)
			middle("›",522,y,14,GOLD if hot else DIM)
			if i<3:
				for n in 10:
					draw_rect(Rect2(390+7*n,y-9,5,9),JADE if n<options[i] else Color("624858"))
				label(_value(i),463,y,11,CREAM,43,HORIZONTAL_ALIGNMENT_RIGHT)
			else:
				middle(_value(i),447,y,12,JADE)
	var msg := note
	if warning:
		msg = "Не удалось записать настройки"
	elif not msg and capturing:
		msg = "Нажмите клавишу   ·   Esc — отмена"
		if COMMANDS.keys()[selected] in MOUSE:
			msg += "   ·   Del — оставить мышь"
	elif not msg and tab:
		msg = "Выберите действие для переназначения" if start<EDITABLE else "В рюкзаке B — кузница, V — примерочная"
	elif not msg:
		msg = DETAILS[selected]
	middle(msg,320,293,11,RED if warning or (capturing and note) else DIM,430)
	button("Подтвердить" if confirm_reset else "Сбросить",RESET,confirm_reset or RESET.has_point(hover))
	button("Назад",EXIT,EXIT.has_point(hover))
	if tab:
		button("‹",PREV,PREV.has_point(hover))
		button("›",NEXT,NEXT.has_point(hover))
		middle("%d / %d"%[start/ROWS+1,COMMANDS.size()/ROWS],320,319,11,GOLD,60)
