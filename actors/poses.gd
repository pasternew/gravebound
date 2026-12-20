extends RefCounted

enum Motion { IDLE, WALK, RUN, ROLL }
const COUNTS := [8,8,10,12]
const START := [0,8,16,26]
const PIVOT := Vector2(32,52)
const SIZE := 64
const DIRECTIONS := 8

static func direction(vector: Vector2) -> int:
	return posmod(roundi(vector.angle() * DIRECTIONS / TAU),DIRECTIONS)

static func heading(index: int) -> Vector2:
	return Vector2.from_angle(index*TAU/DIRECTIONS).snapped(Vector2.ONE*0.001).normalized()
