extends RefCounted

# Local stroke coordinates, radial axis first. Each element has a seal and
# a breaking fragment so the release can be identified without colour.
const SEALS := [
	[0,-4, 7,0, 0,4, 2,0, 0,-4],
	[0,0, 4,-4, 8,0, 4,4, 0,0, 8,0],
	[0,3, 5,-3, 3,2, 8,-3],
	[0,4, 0,-4, 6,-4, 6,4, 3,4, 3,-1],
	[8,0, 2,-3, 0,0, 2,3, 8,0],
	[0,0, 8,0, 5,0, 5,-4, 5,4],
	[0,-4, 5,-4, 8,0, 5,4, 0,4, 0,-4, 3,0, 0,4],
	[0,4, 6,1, 8,-2, 6,-4, 4,-2],
	[0,0, 4,0, 7,-4, 3,-3, 4,0, 7,4, 3,3, 4,0],
	[0,0, 4,-4, 8,0, 4,4, 2,0, 4,-1]
]
const SHARDS := [
	[-8,-2, 0,0, -4,2, -2,0],
	[-4,-3, 3,0, -4,3, -4,-3],
	[-10,1, -6,-2, -5,2, 2,0],
	[-4,3, 0,3, 2,0, 0,-3, -4,-3],
	[-6,0, 0,-2, 2,0, 0,2, -6,0],
	[-4,0, 2,0, 0,0, 0,-2, 0,2],
	[-3,-2, 1,-2, 2,2, -2,2, -3,-2],
	[-9,4, -4,3, 0,0, 1,-3],
	[-4,0, 1,-2, 3,0, 1,2, -4,0, 3,0],
	[-1,-3, 2,0, -1,3, -4,0]
]

static func geometry(id: int, release: bool, t: float, aim: float) -> PackedVector2Array:
	var lines := PackedVector2Array()
	var motif := id%6
	var stroke: Array = SHARDS[id/6] if release else SEALS[id/6]
	var count: int = [5,4,6,3,7,8][motif]
	var u := 1.0-(1.0-t)*(1.0-t)
	for i in count:
		var phase := i*TAU/count
		var a := aim+phase
		var r := 22.0-8*t
		var side := 1 if i%2 else -1
		var drift := Vector2.ZERO
		var spin := 0.0
		if release:
			r = 15+28*u
			match motif:
				0: a += 1.5*u
				1:
					a = aim+(i-1.5)*0.16*(1.0-u)
					r += 7*i*u
				2:
					drift.y = -31*sin(t*PI)+8*t
					spin = side*t*4
				3:
					a = aim+(i-1)*0.62*u
					r += 11*u
				4:
					a += side*0.52*sin(t*PI)
					r -= 12*t*t
				5:
					r = 42-29*u
					spin = PI+t*side
		else:
			match motif:
				0: a -= 0.9*t
				1: a += PI/4
				2: r += side*4*(1-t)
				3: a += 1.1*t
				4: spin = t*PI/2
				5: spin = side*PI*(1-t)
		var center := Vector2.from_angle(a)*r+drift
		var axis := Vector2.from_angle(a+spin)
		var cross := axis.orthogonal()
		var prev := Vector2.ZERO
		for j in range(0,stroke.size(),2):
			var point: Vector2 = (center+axis*stroke[j]+cross*stroke[j+1]).round()
			if j:
				lines.append(prev)
				lines.append(point)
			prev = point
	return lines
