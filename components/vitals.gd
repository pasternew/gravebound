extends Node

signal changed
signal damaged(amount: float)
signal died

@export var max_health := 100.0
@export var max_mana := 100.0
@export var max_stamina := 100.0
@export var mana_per_second := 6.0
@export var stamina_per_second := 32.0
@export var hit_grace := 0.55

@onready var health := max_health
@onready var mana := max_mana
@onready var stamina := max_stamina
var invulnerable := 0.0
var rest_delay := 0.0
var exhausted := false

func tick(delta: float) -> void:
	if health <= 0.0:
		return
	invulnerable = maxf(0,invulnerable-delta)
	rest_delay = maxf(0,rest_delay-delta)
	var before := Vector2(mana,stamina)
	mana = minf(mana + mana_per_second*delta,max_mana)
	if rest_delay <= 0:
		stamina = minf(stamina + stamina_per_second*delta,max_stamina)
	if stamina >= 0.25*max_stamina:
		exhausted = false
	if before != Vector2(mana,stamina):
		changed.emit()

func spend_stamina(cost: float, delay: float) -> bool:
	if health <= 0 or cost < 0 or exhausted or stamina < cost:
		return false
	stamina -= cost
	rest_delay = delay
	if stamina < 0.5:
		exhausted = true
	changed.emit()
	return true

func spend_mana(cost: float) -> bool:
	if health <= 0 or cost < 0 or mana < cost:
		return false
	mana -= cost
	changed.emit()
	return true

var healing_factor := 1.0

func heal(amount: float) -> float:
	if health <= 0 or amount <= 0:
		return 0
	var old := health
	health = minf(health+amount*healing_factor,max_health)
	changed.emit()
	return health-old

func hurt(amount: float) -> float:
	if health <= 0 or amount <= 0 or invulnerable > 0:
		return 0
	var taken := minf(health,amount)
	health -= taken
	invulnerable = hit_grace
	changed.emit()
	damaged.emit(taken)
	if health <= 0:
		died.emit()
	return taken
