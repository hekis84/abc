class_name ColoringBook
extends RefCounted
## Gemensamt för ritboken: sidor, paletter (färg per yta) och sparning.

const PAGES_PATH: String = "res://data/coloring_pages.json"
const SAVE_DIR: String = "user://coloring/"
const SHADER_PATH: String = "res://shaders/coloring.gdshader"
const PALETTE_SIZE: int = 64

static var _pages: Array = []


static func pages() -> Array:
	if _pages.is_empty():
		var f: FileAccess = FileAccess.open(PAGES_PATH, FileAccess.READ)
		if f != null:
			var parsed: Variant = JSON.parse_string(f.get_as_text())
			if typeof(parsed) == TYPE_DICTIONARY:
				_pages = (parsed as Dictionary).get("pages", [])
	return _pages


static func page_key(page: Dictionary) -> String:
	return str(page["labels"]).get_file().trim_suffix("_labels.png")


static func is_unlocked(page: Dictionary) -> bool:
	return LevelManager.is_station_unlocked(int(page["station"])) or LevelManager.get_station_stars(int(page["station"])) > 0


## Palett för sidan: sparad om den finns, annars vit (yta 0 = linjer, svart).
static func load_palette(page: Dictionary) -> Image:
	var path: String = SAVE_DIR + page_key(page) + ".png"
	if FileAccess.file_exists(path):
		var img: Image = Image.load_from_file(path)
		if img != null and img.get_width() == PALETTE_SIZE:
			img.convert(Image.FORMAT_RGBA8)
			return img
	var fresh: Image = Image.create(PALETTE_SIZE, PALETTE_SIZE, false, Image.FORMAT_RGBA8)
	fresh.fill(Color.WHITE)
	fresh.set_pixel(0, 0, Color.BLACK)
	return fresh


static func save_palette(page: Dictionary, img: Image) -> void:
	DirAccess.make_dir_recursive_absolute(SAVE_DIR)
	img.save_png(SAVE_DIR + page_key(page) + ".png")


## Andel ytor som har fått färg (vitt räknas inte).
static func colored_ratio(page: Dictionary, img: Image) -> float:
	var regions: int = int(page.get("regions", 1))
	var colored: int = 0
	for id in range(1, regions + 1):
		if img.get_pixel(id % PALETTE_SIZE, id / PALETTE_SIZE) != Color.WHITE:
			colored += 1
	return float(colored) / float(maxi(regions, 1))


## En TextureRect som visar sidan med färgerna från paletten.
static func make_view(page: Dictionary, palette: ImageTexture) -> TextureRect:
	var view: TextureRect = TextureRect.new()
	view.texture = load(str(page["labels"])) as Texture2D
	view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	view.stretch_mode = TextureRect.STRETCH_SCALE
	view.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = load(SHADER_PATH) as Shader
	mat.set_shader_parameter("palette", palette)
	mat.set_shader_parameter("lines_tex", load(str(page["lines"])) as Texture2D)
	view.material = mat
	return view
