extends RefCounted

const ATLAS := preload("res://art/summons.png")
const ROW := {18:0,29:1,48:2,59:3,20:4,35:5,49:6}
const CELL := Vector2(88,72)
const ORIGIN := Vector2(44,60)
const FADE := 0.32
const RECOVER := 0.24
const CHARGE := 0.32
const SHADOW := Color("08081892")
const MARK := Color("67eac5")

static func frame(a: Dictionary, reduced: bool) -> int:
	var elapsed: float = 9.0-a.life
	var recoil: float = 0.8-a.delay
	if recoil<RECOVER:
		if reduced and a.turret:
			return 24+6
		return 24+clampi(int(recoil*8/RECOVER),0,7)
	if elapsed<0.2 and not reduced:
		return clampi(int(elapsed*40),0,7)
	if a.turret and a.aimed and a.delay<CHARGE:
		return 16+clampi(int((1.0-a.delay/CHARGE)*8),0,7)
	if reduced and not a.walk:
		return 8
	var phase: int = (int(elapsed*(13 if a.walk else 9))+a.offset)%8
	return (16 if a.walk else 8)+phase

static func paint(canvas: Node2D, a: Dictionary, col: int, player: Vector2) -> void:
	var at: Vector2 = a.pos.round()
	var alpha := 0.58 if at.distance_squared_to(player)<19*19 else 1.0
	if col>=32:
		alpha *= (40-col)/8.0
	# A common mint-coloured notch keeps the player's allies distinct from enemies.
	if col<32:
		canvas.draw_rect(Rect2(at+Vector2(-11,-2),Vector2(22,5)),SHADOW)
		canvas.draw_rect(Rect2(at+Vector2(-8,3),Vector2(16,2)),SHADOW)
		canvas.draw_rect(Rect2(at+Vector2(-4,4),Vector2(9,1)),MARK)
		canvas.draw_rect(Rect2(at+Vector2(-2,5),Vector2(5,1)),MARK)
		canvas.draw_rect(Rect2(at+Vector2(0,6),Vector2.ONE),Color.WHITE)
	var source := Rect2(Vector2(col,ROW[a.id])*CELL,CELL)
	canvas.draw_set_transform(at,0,Vector2(-1 if a.left else 1,1))
	canvas.draw_texture_rect_region(ATLAS,Rect2(-ORIGIN,CELL),source,Color(1,1,1,alpha))
	canvas.draw_set_transform(Vector2.ZERO)
