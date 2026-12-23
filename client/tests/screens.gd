extends "res://tests/check.gd"
## Plays a short scripted session through the real interface and saves screenshots to
## the folder given by --shots=DIR. Needs a display (on a server, run under xvfb-run).
## It uses Valmora's levers: run it with --scenario=models/valmora/scenarios/term.toml.


func _initialize() -> void:
	_args()
	await _open_game()
	await _shot("01-start")
	main.advance(12)
	await _settle()
	main.type_lever("basic_rate", 23.0)
	main.type_lever("gov_purchases", 12500000000.0)
	await _settle()
	await _shot("02-pending")
	main.advance(12)
	await _settle()
	main.close_popup()
	main.open_indicator("gov_balance")
	await _settle()
	await _shot("03-indicator")
	main.indicator_card().follow.emit("income_tax_total")
	await _settle()
	await _shot("04-follow")
	main.close_popup()
	main.advance(12)
	await _settle()
	main.advance(12)
	await _settle()
	main.advance(12)
	await _settle()
	await _shot("05-end-of-term")
	quit(0)


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var path := shots.path_join(name + ".png")
	root.get_viewport().get_texture().get_image().save_png(path)
	print("saved ", path)
