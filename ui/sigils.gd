extends RefCounted

const Boons = preload("res://progression/boons.gd")
# Nine-pixel school crests. The outer marks distinguish the six invocations.
const RUNES := [
	[16,24,44,110,239,247,247,102,60],
	[16,146,84,56,511,56,84,146,16],
	[12,24,48,96,254,12,24,48,96],
	[124,254,511,313,313,495,124,84,84],
	[16,16,56,124,254,510,446,220,120],
	[16,124,511,495,254,238,108,56,16],
	[16,40,68,146,297,511,238,124,56],
	[0,6,9,254,0,510,132,120,0],
	[130,198,108,56,254,387,238,124,40],
	[124,130,281,293,341,329,281,130,124]
]
const MOTIFS := [
	[0,2,4,6],[1,5],[0,3,5],[2,6],[1,3,5,7],[0,1,2,3,4,5,6,7]
]

static func draw(canvas: Node2D, id: int, point: Vector2, scale_px := 2) -> void:
	var school := id/6
	var col := Color(Boons.HUES[school])
	var core := point.round()
	canvas.draw_circle(core,7*scale_px,Color("100e20"))
	for i in 3:
		canvas.draw_circle(core,(6-i)*scale_px,Color(col,0.07))
	var shape: Array = RUNES[school]
	for row in 9:
		for x in 9:
			if shape[row] & (256>>x):
				var top: bool = row==0 or not shape[row-1] & (256>>x)
				var tint := col.lightened(0.58) if top else col.darkened(row*0.036)
				var p := core+Vector2(x-4.5,row-4.5)*scale_px
				canvas.draw_rect(Rect2(p.round(),Vector2.ONE*scale_px),tint)
	for mark in MOTIFS[id%6]:
		var d := Vector2.UP.rotated(mark*TAU/8)
		var p := core+d*6*scale_px
		canvas.draw_line((p-d.orthogonal()*scale_px).round(),(p+d*scale_px).round(),col)
		canvas.draw_line((p+d*scale_px).round(),(p+d.orthogonal()*scale_px).round(),col)
		canvas.draw_circle(p.round(),1,Color("ffefbd"))
