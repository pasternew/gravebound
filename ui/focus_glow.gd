extends RefCounted

# A short ease on the focused item. Only redraw during the transition.
var index := -1
var amount := 1.0

func update(panel: CanvasItem, next: int, dt: float, reduced: bool) -> void:
	if index!=next:
		index = next
		amount = 0.0
	if amount<1.0:
		amount = 1.0 if reduced else minf(1.0,amount+dt*7.0)
		panel.queue_redraw()

func lift(item: int, pixels := 4) -> int:
	return roundi(pixels*(1.0-pow(1.0-amount,3))) if item==index else 0

static func fit(text: String, size: int, width: int) -> String:
	var font := ThemeDB.fallback_font
	if font.get_string_size(text,0,-1,size).x<=width:
		return text
	while text and font.get_string_size(text+"…",0,-1,size).x>width:
		text = text.left(-1)
	return text+"…"
