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
					box.field.effects.number(box.global_position,str(ceili(taken)),Color(COLORS[key]))
				if box.vitals.health<=0:
					return
		if e.time<=0.00001:
			effects.erase(key)
			if key=="shield":
				barrier = 0

func paint(canvas: Node2D, y: int) -> void:
	var x := -4*mini(5,effects.size())
	for key in effects:
		var col := Color(COLORS[key])
		var pos := Vector2(x+4,y)
		canvas.draw_circle(pos,4,Color("141024"))
		canvas.draw_arc(pos,3,0,TAU*minf(1,effects[key].time),10,col)
		canvas.draw_line(pos+Vector2(-1,1),pos+Vector2(1,-1),col,2)
		x += 8
		if x>=20:
			break
