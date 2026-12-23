extends "res://ui/panel.gd"

const HOME := Rect2(536,271,96,81)
const FIELD := Rect2(532,62,100,64)
const HAVEN := preload("res://art/haven.png")
const COURT := preload("res://art/court.png")

var world: Node
var bounds := Rect2()
var map_rect := Rect2()
var update_in := 0.0
var hovered := false

func setup(court: Node) -> void:
	world = court
	process_mode = Node.PROCESS_MODE_PAUSABLE

func _process(dt: float) -> void:
	var safe: bool = world.arena.safe
	visible = world.get_parent().preferences.minimap
	if not visible or not world.player.enabled:
		return
	update_in -= dt
	if update_in>0:
		return
	update_in = 1.0/15
	var region := HOME if safe else FIELD
	map_rect = region.grow(-5)
	if safe:
		bounds = Rect2(world.village.ORIGIN,HAVEN.get_size())
	elif world.run.stage==world.run.Stage.OFF:
		bounds = Rect2(Vector2.ZERO,world.EXTENT)
	else:
		bounds = Rect2(world.run.ORIGIN,world.run.SIZE)
	hovered = safe and region.has_point(get_local_mouse_position())
	# The map never obscures the player, even near a camera limit.
	var on_screen: Vector2 = world.player.get_global_transform_with_canvas().origin
	modulate.a = 0.28 if region.grow(20).has_point(on_screen-Vector2(0,16)) else 0.93
	queue_redraw()

func project(point: Vector2) -> Vector2:
	return (map_rect.position+(point-bounds.position)*map_rect.size/bounds.size).round()

func _pin(point: Vector2, tint: Color, size := 2) -> void:
	var p := project(point)
	draw_circle(p,size+1,INK)
	draw_rect(Rect2(p-Vector2.ONE*size,Vector2.ONE*(2*size+1)),tint)

func _portal(point: Vector2, tint: Color) -> void:
	var p := project(point)
	draw_circle(p,5,INK)
	gem(p.x,p.y,4,tint)

func _draw() -> void:
	if not bounds.has_area():
		return
	var safe: bool = world.arena.safe
	var run: Node = world.run
	var training: bool = run.stage==run.Stage.OFF
	var terrain: Texture2D = HAVEN if safe else (COURT if training else world.terrain.texture)
	var rim := GOLD if hovered else Color("b88153")
	frame(map_rect.grow(5),rim)
	draw_texture_rect(terrain,map_rect,false,Color("9993b0"))
	for corner in [map_rect.position,map_rect.end,Vector2(map_rect.position.x,map_rect.end.y),Vector2(map_rect.end.x,map_rect.position.y)]:
		gem(corner.x,corner.y,2,rim)
	var view: Vector2 = get_viewport_rect().size/world.camera.zoom
	var origin := project(world.camera.get_screen_center_position()-view*0.5)
	var window := Rect2(origin,(view*map_rect.size/bounds.size).round()).intersection(map_rect)
	draw_rect(window,Color("bbdcf066"),false)
	if safe:
		for i in 7:
			_pin(world.destination(i),GOLD)
		if world.contracts.ready_count():
			_portal(world.destination(6),JADE)
		_portal(world.arch.position,Color("ce9bff"))
		_portal(world.gate.position,Color("a7c7ff"))
		_portal(world.FOREST_GATE,JADE)
	elif training:
		_portal(world.gate.position,JADE)
		for point in world.SHRINES:
			_pin(point,JADE)
	else:
		if run.zone>=0 and run.stage in [run.Stage.WAVE,run.Stage.BOSS]:
			var event_point: Vector2 = run.omens.icon_point()
			if event_point:
				_portal(event_point,GOLD)
			if run.zone in [2,4] or (run.zone==0 and not run.frontier.silenced):
				_portal(run.START+run.frontier.marker,run.Regions.COLOR[run.zone])
			for soul in run.frontier.souls:
				_pin(run.START+soul.pos,JADE)
		if run.delve.camp:
			_portal(run.START+run.delve.NEXT,JADE)
			_portal(run.START+run.delve.EXIT,GOLD)
			if run.delve.passage:
				_portal(run.START+run.delve.PASS,Color("d792ff"))
			if not run.delve.bought:
				_pin(run.START+run.delve.TRADE,GOLD)
			if not run.delve.found:
				_pin(run.START+run.delve.CACHE,GOLD)
		if run.loot.chest and not run.loot.opened:
			_pin(run.loot.chest,GOLD)
		if run.forest and run.trail.rest:
			var trail = run.trail
			_portal(run.START+trail.NORTH,JADE)
			_portal(run.START+trail.SOUTH,GOLD)
			if (run.wave==2 and not trail.bought) or (run.wave==1 and not trail.thicket):
				_pin(run.START+trail.TRADE,GOLD if run.wave==2 else RED)
			if run.wave==1 and not trail.used and not trail.thicket and trail.event!=2:
				_pin(run.START+trail.SHRINE,Color("83caff"))
	if not safe:
		for unit in world.arena.units:
			if unit.vitals.health<=0:
				continue
			if not training and (unit.elite or unit==run.boss):
				_portal(unit.position,RED)
			else:
				_pin(unit.position,RED,1)
	var p := project(world.player.position)
	var d := Vector2.from_angle(world.player.facing*TAU/8)
	draw_circle(p,5,INK)
	draw_arc(p,5,0,TAU,16,JADE)
	draw_colored_polygon([p+d*5,p-d*3+d.orthogonal()*3,p-d*3-d.orthogonal()*3],Color.WHITE)
