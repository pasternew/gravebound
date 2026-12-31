extends RefCounted

const COLORS := {
	"burn":"ff7e42","freeze":"a3f6ff","poison":"8bef66","bleed":"ff455c","stun":"ffdb76",
	"slow":"638dff","curse":"c98eef","weak":"ac889b","silence":"e6c4eb","fear":"dc68aa",
	"regen":"6adba6","immune":"fff4ba","haste":"6ce7ef","shield":"8aafff","fury":"ff7f55"
}
const NAMES := {
	"burn":"Ожог","freeze":"Лёд","poison":"Яд","bleed":"Кровь","stun":"Оглушение","slow":"Холод",
	"curse":"Порча","weak":"Слабость","silence":"Немота","fear":"Страх","regen":"Лечение","immune":"Защита",
	"haste":"Ускорение","shield":"Щит","fury":"Ярость"
}
const ELEMENTS := {"fire":"burn","ice":"slow","poison":"poison","blood":"bleed","earth":"stun","dark":"curse","void":"weak"}
const HARD := ["stun","fear","freeze"]
const TICKS := ["burn","bleed","poison","regen"]
const ICONS := {
	"burn":[4,6,23,31,14], "freeze":[21,14,31,14,21], "poison":[14,31,21,14,10],
	"bleed":[4,4,14,29,14], "stun":[4,31,14,14,17], "slow":[31,10,4,10,31],
	"curse":[17,10,14,4,4], "weak":[18,21,10,4,4], "silence":[5,10,21,10,20],
	"fear":[14,21,31,21,17], "regen":[4,4,31,4,4], "immune":[4,10,17,10,4],
	"haste":[18,9,18,9,18], "shield":[31,17,17,10,4], "fury":[21,31,10,14,4]
}
static var badges := {}

static func badge(key: String) -> Texture2D:
	if not badges.has(key):
		var img := Image.create_empty(5,5,false,Image.FORMAT_RGBA8)
		for y in 5:
			for x in 5:
				if ICONS[key][y] & (16>>x):
					img.set_pixel(x,y,Color(COLORS[key]))
		badges[key] = ImageTexture.create_from_image(img)
	return badges[key]
var effects := {}
var control_lock := 0.0
var barrier := 0.0
var boss := false

func clear() -> void:
	effects.clear()
	control_lock = 0
	barrier = 0

func has(key: String) -> bool:
	return effects.has(key)

func apply(key: String, seconds: float, power := 1.0) -> bool:
	if not COLORS.has(key) or seconds<=0:
		return false
	if key in HARD:
		if control_lock>0:
			return false
		seconds = minf(0.42 if boss else 1.4,seconds)
		control_lock = seconds+(2.6 if boss else 0.85)
	elif boss and key not in ["shield","immune","regen","haste"]:
		seconds *= 0.6
	if key=="shield":
		barrier = maxf(barrier,power)
	var old: Dictionary = effects.get(key,{})
	var layers := mini(3 if key in ["slow","poison","bleed"] else 1,old.get("layers",0)+1)
	effects[key] = {"time":maxf(seconds,old.get("time",0)),"layers":layers,"power":maxf(power,old.get("power",0)),"tick":old.get("tick",0.5)}
	if key=="slow" and layers>=2 and apply("freeze",0.95):
		effects.erase("slow")
	return true

func absorb(amount: float) -> float:
	var used := minf(amount,barrier)
	barrier -= used
	if barrier<=0:
		effects.erase("shield")
	return amount-used

func pace() -> float:
	if has("freeze") or has("stun"):
		return 0
	return (1.32 if has("haste") else 1.0)*(0.58 if has("slow") else 1.0)

func tick(dt: float, box: Area2D) -> void:
	control_lock = maxf(0,control_lock-dt)
	if effects.is_empty():
		return
	for key in effects.keys():
		# A previous damage tick can consume the shield during this pass.
		if not effects.has(key):
			continue
		var e: Dictionary = effects[key]
		e.time -= dt
		e.tick -= dt
		if key in TICKS and e.tick<=0.00001:
			e.tick += 0.5
			if key=="regen":
				box.vitals.heal(e.power)
			elif not has("immune") and box.vitals.invulnerable<=0:
				var taken: float = box.vitals.hurt(absorb(e.power*e.layers))
				if taken>0:
					box.field.effects.number(box.global_position,str(ceili(taken)),Color(COLORS[key]),false,box.get_parent())
				if box.vitals.health<=0:
					return
		if e.time<=0.00001:
			effects.erase(key)
			if key=="shield":
				barrier = 0

func paint(canvas: Node2D, y: int) -> void:
	var x := -5*mini(5,effects.size())
	for key in effects:
		var col := Color(COLORS[key])
		canvas.draw_rect(Rect2(x,y-5,9,10),Color("141024"))
		canvas.draw_texture(badge(key),Vector2(x+2,y-3))
		canvas.draw_rect(Rect2(x+1,y+3,ceili(7*minf(1,effects[key].time)),1),col)
		x += 10
		if x>=25:
			break
