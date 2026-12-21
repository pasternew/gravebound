extends Node

const Weapon = preload("res://combat/weapon.gd")
const Strike = preload("res://combat/strike.gd")
const Pose = preload("res://actors/poses.gd")
const KIT := [preload("res://combat/sword.tres"),preload("res://combat/bow.tres"),preload("res://combat/staff.tres")]
enum Phase { READY, WINDUP, ACTIVE, RECOVER, GUARD, STAGGER }

var hero: CharacterBody2D
var field: Node
var stats: Node
var weapon: Weapon = KIT[0]
var loadout := KIT.duplicate()
var secondary := 1
var phase := Phase.READY
var elapsed := 0.0
var charge := 0.0
var special := false
var heavy := false
var counter := false
var rush := false
var combo := 0
var chain_left := 0.0
var parry_left := 0.0
var riposte_left := 0.0
var guard_delay := 0.0
var cooldowns := [0.0,0.0,0.0]
var direction := Vector2.DOWN
var packet
var auto := false
var pending := 0.0
var pending_special := false
var aim_device := 0
var pointer := Vector2.ZERO
var forms := preload("res://combat/arsenal_forms.gd").new()
var master_move := false
var pending_heavy := false
var strong := false
var rate := 1.0
var rank := 1
var rng := RandomNumberGenerator.new()

func setup(actor: CharacterBody2D, arena: Node) -> void:
	hero = actor
	stats = hero.vitals
	field = arena
	field.add_child(forms)
	forms.setup(self)
	pointer = hero.get_viewport().get_mouse_position()

func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion or event is InputEventMouseButton:
		pointer = event.position
		aim_device = -1
	elif event is InputEventJoypadButton or event is InputEventJoypadMotion:
		aim_device = event.device

func select_class(kind: int) -> bool:
	if not field.safe or phase!=Phase.READY or kind<0 or kind>=30:
		return false
	var chosen: Weapon = hero.bag.make_class(kind)
	loadout[chosen.style] = chosen
	equip_resource(chosen)
	return true

func active_time() -> float:
	return maxf(weapon.active,forms.count*0.055)

func critical_factor() -> float:
	return weapon.multiplier+hero.bonus("crit_damage")*0.01

func reset() -> void:
	forms.clear()
	master_move = false
	pending_heavy = false
	strong = false
	phase = Phase.READY
	pending = 0
	packet = null
	combo = 0
	chain_left = 0
	parry_left = 0
	riposte_left = 0
	guard_delay = 0
	charge = 0
	counter = false
	special = false
	rush = false
	heavy = false
	elapsed = 0
	auto = false

func equip(slot: int) -> void:
	if phase != Phase.READY or slot<0 or slot>=KIT.size():
		return
	if slot>0:
		secondary = slot
	equip_resource(loadout[slot])

func equip_resource(item: Weapon) -> void:
	if phase!=Phase.READY or not item:
		return
	weapon = item
	if item.style!=Weapon.Style.BLADE:
		secondary = item.style
	hero.progress_changed.emit()
	combo = 0
	chain_left = 0
	pending = 0

func nearest() -> Node2D:
	var best: Node2D
	var distance := weapon.reach+10.0
	for unit in field.units:
		if not is_instance_valid(unit) or unit.vitals.health<=0:
			continue
		var d := hero.global_position.distance_to(unit.global_position)
		if d<distance and field.hitbox.clear_path(hero.global_position,unit.global_position):
			best = unit
			distance = d
	return best

func aim() -> Vector2:
	if auto:
		var target := nearest()
		if target:
			return hero.global_position.direction_to(target.global_position)
	if aim_device>=0 and Input.get_connected_joypads().has(aim_device):
		var stick := Vector2(Input.get_joy_axis(aim_device,JOY_AXIS_RIGHT_X),Input.get_joy_axis(aim_device,JOY_AXIS_RIGHT_Y))
		if stick.length()>0.25:
			return stick.normalized()
		return Pose.heading(hero.facing)
	var delta := hero.get_canvas_transform().affine_inverse()*pointer-hero.global_position+Vector2(0,16)
	return delta.normalized() if delta.length()>3 else Pose.heading(hero.facing)

func can_roll() -> bool:
	return phase in [Phase.READY,Phase.GUARD,Phase.WINDUP] or (phase==Phase.RECOVER and elapsed>=0.075)

func cancel_for_roll() -> void:
	phase = Phase.READY
	packet = null
	pending = 0
	charge = 0
	parry_left = 0

func pace() -> float:
	match phase:
		Phase.STAGGER: return 0
		Phase.GUARD: return 0.45
		Phase.WINDUP: return 0.98 if weapon.kind==20 else 0.55
		Phase.ACTIVE: return 0.18
		Phase.RECOVER: return 0.66
	return 1

func tick(dt: float, rolling: bool) -> void:
	for i in cooldowns.size():
		cooldowns[i] = maxf(0,cooldowns[i]-dt)
	if field.safe:
		return
	forms.tick(dt)
	read_inputs()
	parry_left = maxf(0,parry_left-dt)
	riposte_left = maxf(0,riposte_left-dt)
	guard_delay = maxf(0,guard_delay-dt)
	chain_left = maxf(0,chain_left-dt)
	pending = maxf(0,pending-dt)
	if rolling:
		return
	elapsed += dt*(rate if phase in [Phase.WINDUP,Phase.ACTIVE,Phase.RECOVER] else 1.0)
	var guard: bool = Input.is_action_pressed("guard") and not stats.exhausted and stats.stamina>=2
	match phase:
		Phase.READY:
			if guard and guard_delay<=0 and pending<=0:
				_enter(Phase.GUARD)
				direction = aim()
				parry_left = 0.15
			elif pending>0 or (auto and nearest()!=null):
				_begin(pending>0 and pending_special)
		Phase.GUARD:
			direction = aim()
			if not guard or pending>0:
				guard_delay = 0.19
				parry_left = 0
				_enter(Phase.READY)
				if pending>0:
					_begin(pending_special)
		Phase.WINDUP:
			direction = aim()
			var windup := weapon.windup*(1.55 if special or strong else 1.0)
			if not strong and not special and not rush and not counter and Input.is_action_pressed("strike"):
				charge = clampf((elapsed-windup)/0.55,0,1)
				if charge<1:
					return
			if elapsed>=windup or rush or counter:
				_release()
		Phase.ACTIVE:
			if elapsed>=active_time():
				_enter(Phase.RECOVER)
				packet = null
			else:
				forms.tick_active()
		Phase.RECOVER:
			if elapsed>=weapon.recovery*(1.35 if heavy else 1.0):
				_enter(Phase.READY)
		Phase.STAGGER:
			if elapsed>=0.3:
				_enter(Phase.READY)

func read_inputs() -> void:
	if Input.is_action_just_pressed("blade"):
		equip(0)
	elif Input.is_action_just_pressed("ranged"):
		equip(secondary)
	elif Input.is_action_just_pressed("swap_ranged"):
		equip(3-secondary)
	if Input.is_action_just_pressed("auto_aim"):
		auto = not auto
	if Input.is_action_just_pressed("strike") or Input.is_action_just_pressed("special") or Input.is_action_just_pressed("heavy"):
		pending_heavy = Input.is_action_just_pressed("heavy")
		pending = 0.19
		pending_special = Input.is_action_just_pressed("special")

func _enter(next: int) -> void:
	phase = next
	elapsed = 0.0

func _begin(alt: bool) -> void:
	pending = 0
	strong = pending_heavy and not alt
	pending_heavy = false
	rank = hero.mastery(weapon.kind)
	rate = 1+hero.bonus("haste")*0.01
	if alt and cooldowns[weapon.style]>0:
		return
	if weapon.style==Weapon.Style.STAFF and (hero.hurtbox.conditions.has("silence") or stats.mana<(weapon.special_cost if alt else weapon.mana)*(1-hero.bonus("cost")*0.01)):
		return
	special = alt
	counter = riposte_left>0
	rush = not alt and hero.roll_delay>0.08
	direction = aim()
	charge = 0.0
	_enter(Phase.WINDUP)

func _release() -> void:
	master_move = not special and ((rank>=10 and combo==3 and chain_left>0) or (rank>=50 and rush) or (rank>=100 and counter))
	heavy = strong or special or charge>=0.6 or counter or rush or master_move
	var discount: float = maxf(0.25,1.0-hero.bonus("cost")*0.01-0.002*(rank-1))
	var cost := weapon.special_cost if special else (15.0 if charge>=0.6 or strong else 0.0)
	if weapon.style==Weapon.Style.STAFF:
		if not stats.spend_mana((weapon.special_cost if special else weapon.mana*(1.65 if strong else 1+charge))*discount):
			_enter(Phase.READY)
			return
	elif cost>0 and not stats.spend_stamina(cost*discount,0.48):
		_enter(Phase.READY)
		return
	if special:
		cooldowns[weapon.style] = weapon.cooldown*(1-hero.bonus("cdr")*0.01)
	if counter:
		riposte_left = 0
	combo = (combo%(4 if rank>=10 else 3)+1 if chain_left>0 else 1) if not special else 0
	if combo==3 and weapon.style==Weapon.Style.BLADE and hero.tree.Trait.STEEL in hero.tree.learned:
		hero.hurtbox.conditions.apply("fury",2.0)
	chain_left = 0.86
	_enter(Phase.ACTIVE)
	forms.begin()
	if master_move:
		var echo = _strike(direction)
		echo.damage *= 0.45
		echo.targets = 12
		echo.status = &"weak" if rank<50 else &"stun"
		forms.add_wave(echo,"quake",135+rank,0.55,32)

func _strike(dir: Vector2):
	var bonus: float = (1.0+charge*1.15)*(1.55 if strong else 1.0)
	if rank>=25:
		bonus *= 1.10
	if master_move and rank==100:
		bonus *= 1.35
	if counter:
		bonus *= 1.75
	if rush:
		bonus *= 1.35
	if special:
		bonus *= 1.55
	var finisher := weapon.passive==&"third_cut" and combo==3
	if finisher:
		bonus *= 1.55
	var hit := Strike.new(hero,dir,weapon.damage*bonus,weapon.push*(1.7 if heavy or finisher else 1))
	hit.critical = counter or rng.randf()<hero.career.crit_chance(weapon)
	hit.heavy = heavy or finisher
	hit.weapon_kind = weapon.kind
	hit.vamp = weapon.vamp
	hit.status = weapon.status
	if weapon.duration>0:
		hit.duration = weapon.duration
	if weapon.kind==2 and combo>=2:
		hit.status = &"bleed"
	if weapon.kind==17 and counter:
		hit.status = &"stun"
		hit.damage *= 1.3
	if hit.critical:
		hit.damage *= critical_factor()
	hit.pierce = minf(1,weapon.penetration+hero.bonus("pierce")*0.01)
	hit.element = weapon.element
	if special and weapon.style!=Weapon.Style.BOW and weapon.kind!=11:
		hit.radial = true
		hit.center = hero.global_position
	hit.targets = weapon.targets
	if weapon.passive==&"full_draw" and charge>=0.6:
		hit.targets = 3
		hit.pierce = 1.0
	if weapon.style==Weapon.Style.BOW and hero.tree.Trait.VOLLEY in hero.tree.learned:
		hit.targets += 1
	if weapon.passive==&"resonance":
		hit.splash = 43+charge*18
	if hit.heavy and weapon.style==Weapon.Style.BLADE:
		hit.sunder = 2.5
	return hit

func defend(hit) -> StringName:
	if phase!=Phase.GUARD or direction.dot(-hit.direction)<0.25:
		return &"hit"
	if parry_left>0:
		riposte_left = 0.85
		parry_left = 0
		if hero.tree.Trait.BASTION in hero.tree.learned:
			hero.hurtbox.conditions.apply("shield",4.0,18+hero.bonus("barrier"))
		return &"parry"
	if stats.spend_stamina(9 if weapon.kind==17 else 18,0.6):
		return &"block"
	stats.spend_stamina(stats.stamina,0.7)
	_enter(Phase.STAGGER)
	return &"break"

func pose_index() -> int:
	match phase:
		Phase.GUARD: return [36,50,58][weapon.style]+mini(7,int(elapsed*32))
		Phase.STAGGER: return 44+mini(5,int(elapsed*20))
		Phase.WINDUP: return weapon.style*12+mini(3,int(elapsed/weapon.windup*4))
		Phase.ACTIVE: return weapon.style*12+4+mini(3,int(elapsed/active_time()*4))
		Phase.RECOVER: return weapon.style*12+8+mini(3,int(elapsed/weapon.recovery*4))
	return -1
