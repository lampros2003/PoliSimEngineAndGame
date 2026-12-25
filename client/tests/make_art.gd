extends SceneTree
## A flat field without rays (scripts/plate.gd). In the main colour, Commons green.
## Makes the game's own icon and opening picture from the plate that heads its
## sheets (scripts/plate.gd), so they are in the house style and from the same open pictograms:
##   client/icon.png    256 x 256: the seat of government in a roundel on a green field;
##   client/splash.png  the same over the game's name, shown on the ground while the game loads;
##   client/grain.png   the paper's grain (`Palette.PAPER_GRAIN`), from noise with a fixed seed.
## Needs a display (on a server, under xvfb-run); run it again after changing the plate, and
## commit what it writes:
##   godot --rendering-driver opengl3 --path client --script res://tests/make_art.gd

const Palette := preload("res://scripts/palette.gd")
const Plate := preload("res://scripts/plate.gd")


func _initialize() -> void:
	await _render(Vector2i(256, 256), func(canvas: Control) -> void:
		Plate.paint(canvas, Rect2(8, 8, 235, 235), "parliament", Palette.MAIN, PackedStringArray(), 24), "res://icon.png")
	await _render(Vector2i(560, 330), func(canvas: Control) -> void:
		Plate.paint(canvas, Rect2(170, 10, 215, 215), "parliament", Palette.MAIN, PackedStringArray(), 24)
		var face := Palette.display(500)
		var words := "PoliSim"
		var wide := face.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 64).x
		canvas.draw_string(face, Vector2((560.0 - wide) / 2.0, 308.0), words, HORIZONTAL_ALIGNMENT_LEFT, -1, 64, Palette.INK), "res://splash.png")
	_grain().save_png(ProjectSettings.globalize_path("res://grain.png"))
	print("art: wrote client/icon.png, client/splash.png and client/grain.png")
	quit(0)


## Draws on a clear ground of `size` pixels and saves the picture to `path`.
func _render(size: Vector2i, draw: Callable, path: String) -> void:
	var view := SubViewport.new()
	view.size = size
	view.transparent_bg = true
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var canvas := Control.new()
	canvas.size = Vector2(size)
	canvas.draw.connect(func() -> void: draw.call(canvas))
	view.add_child(canvas)
	for i in 6:
		await process_frame
	await RenderingServer.frame_post_draw
	view.get_texture().get_image().save_png(ProjectSettings.globalize_path(path))
	view.queue_free()


## The side of the grain's tile. At 256 px a soft mottle in it read as a blotch repeating across the
## start screen; the tile is larger now and holds fine grain only, so no shape in it is large
## enough to be seen again.
const GRAIN_TILE := 512


## Fine fibre (noise a few pixels across) with a little texture a little larger, in ink at no more
## than Palette.GRAIN.
static func _grain() -> Image:
	var fibre := FastNoiseLite.new()
	fibre.noise_type = FastNoiseLite.TYPE_VALUE_CUBIC
	fibre.frequency = 0.4
	fibre.fractal_type = FastNoiseLite.FRACTAL_NONE
	fibre.seed = 7
	var tooth := FastNoiseLite.new()
	tooth.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	tooth.frequency = 0.08
	tooth.fractal_type = FastNoiseLite.FRACTAL_NONE
	tooth.seed = 11
	var fine := fibre.get_seamless_image(GRAIN_TILE, GRAIN_TILE).get_data()
	var mid := tooth.get_seamless_image(GRAIN_TILE, GRAIN_TILE).get_data()
	# Ink in every pixel, its alpha from the noise; written as bytes, once.
	var ink := [roundi(Palette.INK.r * 255.0), roundi(Palette.INK.g * 255.0), roundi(Palette.INK.b * 255.0)]
	var data := PackedByteArray()
	data.resize(GRAIN_TILE * GRAIN_TILE * 4)
	var top := Palette.GRAIN * 255.0
	for i in GRAIN_TILE * GRAIN_TILE:
		var v := (0.75 * fine[i] + 0.25 * mid[i]) / 255.0
		data[i * 4] = ink[0]
		data[i * 4 + 1] = ink[1]
		data[i * 4 + 2] = ink[2]
		data[i * 4 + 3] = roundi(top * clampf((v - 0.35) / 0.65, 0.0, 1.0))
	return Image.create_from_data(GRAIN_TILE, GRAIN_TILE, false, Image.FORMAT_RGBA8, data)
