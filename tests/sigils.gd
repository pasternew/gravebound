extends "res://tests/character.gd"

const Effects = preload("res://combat/effects.gd")
const Spells = preload("res://combat/spells.gd")

func run() -> void:
	var seen := {}
	var fx := Effects.new()
	root.add_child(fx)
	for id in Spells.BOOK.size():
		for release in [false,true]:
			var start := Effects.Sigils.geometry(id,release,0,0)
			var finish := Effects.Sigils.geometry(id,release,0.8,0)
			expect(start!=finish and start.size()%2==0,"animated pairs")
			seen[hash([start,finish])] = true
			fx.sigil(id,Vector2(320,180),Vector2.RIGHT,Color.WHITE,release,0.3)
			fx.advance(0.13)
			if video:
				await RenderingServer.frame_post_draw
			fx.advance(0.18)
			expect(fx.items.is_empty() and not fx.seals,"expired")
	expect(seen.size()==120,"distinct geometry without colour")
	for i in 12:
		fx.sigil(i,Vector2.ZERO,Vector2.RIGHT,Color.WHITE,false,0.2)
	expect(fx.items.size()==4,"bounded")
	fx.clear()
	fx.reduced = true
	fx.sigil(5,Vector2.ZERO,Vector2.RIGHT,Color.WHITE,true,0.3)
	expect(not fx.seals and fx.items.is_empty(),"quiet mode")
	print("Sigils: ",checks," checks, ",failures," failures")
	quit(1 if failures else 0)
