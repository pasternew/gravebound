extends AnimatedSprite2D

const Pose = preload("res://actors/poses.gd")
const SHEET := preload("res://art/warden.png")
const M = Pose.Motion
var cycle := 0.0
var heading := 2
var motion := M.IDLE

func _ready() -> void:
	var frames := SpriteFrames.new()
	for i in Pose.START[-1]+Pose.COUNTS[-1]:
		for d in Pose.DIRECTIONS:
			var atlas := AtlasTexture.new()
			atlas.atlas = SHEET
			atlas.region = Rect2(d*64,i*64,64,64)
			frames.add_frame(&"default",atlas)
	frames.add_animation(&"combat")
	for i in 528:
		var part := AtlasTexture.new()
		part.atlas = preload("res://art/actions.png")
		part.region = Rect2((i%8)*96,floori(i/8.0)*96,96,96)
		frames.add_frame(&"combat",part)
	sprite_frames = frames
	frames.add_animation(&"arsenal")
	for i in 352:
		var part := AtlasTexture.new()
		part.atlas = preload("res://art/arsenal_poses.png")
		part.region = Rect2((i%8)*64,(i/8)*64,64,64)
		frames.add_frame(&"arsenal",part)
	centered = false
	offset = -Pose.PIVOT
	update_pose(M.IDLE,2,0,0,0)

func update_pose(next: int, direction: int, dt: float, distance: float, roll_fraction: float) -> void:
	animation = &"default"
	offset = -Pose.PIVOT
	if motion != next:
		if motion == M.IDLE or next == M.IDLE or next == M.ROLL:
			cycle = 0
		motion = next
	heading = direction
	match motion:
		M.IDLE: cycle += dt/1.35
		M.WALK: cycle += distance/32.0
		M.RUN: cycle += distance/48.0
		M.ROLL: cycle = clampf(roll_fraction,0,0.999)
	cycle = fposmod(cycle,1.0)
	var row: int = Pose.START[motion] + int(cycle*Pose.COUNTS[motion])
	frame = row*Pose.DIRECTIONS + heading

func show_action(row: int, direction: int) -> void:
	var kind: int = get_parent().combat.weapon.kind
	if kind not in [0,18,23] and (row<44 or row>=50):
		animation = &"arsenal"
		offset = -Pose.PIVOT
		frame = (row if row<44 else 36+row%8)*8+direction
		return
	animation = &"combat"
	offset = -Pose.PIVOT-Vector2(16,16)
	frame = row*8+direction

func trail() -> void:
	var ghost := Sprite2D.new()
	ghost.texture = sprite_frames.get_frame_texture(&"default",frame)
	ghost.offset = offset
	ghost.centered = false
	ghost.modulate = Color(0.35,0.97,1.0,0.42)
	ghost.z_index = -1
	get_parent().get_parent().add_child(ghost)
	ghost.global_position = global_position.round()
	var fade := ghost.create_tween()
	fade.tween_property(ghost,"modulate:a",0.0,0.14)
	fade.tween_callback(ghost.queue_free)
