class_name PixelFont
extends RefCounted

# hand-drawn 5x7 capitals, lower case maps to the same shapes.
# use sizes that are a multiple of SIZE or the pixels come out uneven

const SIZE := 8
const ASCENT := 7

const GLYPHS := {
	"A": ".###./#...#/#...#/#####/#...#/#...#/#...#",
	"B": "####./#...#/#...#/####./#...#/#...#/####.",
	"C": ".####/#..../#..../#..../#..../#..../.####",
	"D": "####./#...#/#...#/#...#/#...#/#...#/####.",
	"E": "#####/#..../#..../####./#..../#..../#####",
	"F": "#####/#..../#..../####./#..../#..../#....",
	"G": ".####/#..../#..../#.###/#...#/#...#/.####",
	"H": "#...#/#...#/#...#/#####/#...#/#...#/#...#",
	"I": "###/.#./.#./.#./.#./.#./###",
	"J": "..###/...#./...#./...#./...#./#..#./.##..",
	"K": "#...#/#..#./#.#../##.../#.#../#..#./#...#",
	"L": "#..../#..../#..../#..../#..../#..../#####",
	"M": "#...#/##.##/#.#.#/#.#.#/#...#/#...#/#...#",
	"N": "#...#/##..#/##..#/#.#.#/#..##/#..##/#...#",
	"O": ".###./#...#/#...#/#...#/#...#/#...#/.###.",
	"P": "####./#...#/#...#/####./#..../#..../#....",
	"Q": ".###./#...#/#...#/#...#/#.#.#/#..#./.##.#",
	"R": "####./#...#/#...#/####./#.#../#..#./#...#",
	"S": ".####/#..../#..../.###./....#/....#/####.",
	"T": "#####/..#../..#../..#../..#../..#../..#..",
	"U": "#...#/#...#/#...#/#...#/#...#/#...#/.###.",
	"V": "#...#/#...#/#...#/#...#/.#.#./.#.#./..#..",
	"W": "#...#/#...#/#...#/#.#.#/#.#.#/##.##/#...#",
	"X": "#...#/#...#/.#.#./..#../.#.#./#...#/#...#",
	"Y": "#...#/#...#/.#.#./..#../..#../..#../..#..",
	"Z": "#####/....#/...#./..#../.#.../#..../#####",
	"0": ".###./#...#/#...#/#...#/#...#/#...#/.###.",
	"1": "..#../.##../..#../..#../..#../..#../.###.",
	"2": ".###./#...#/....#/..##./.#.../#..../#####",
	"3": "####./....#/....#/.###./....#/....#/####.",
	"4": "#..#./#..#./#..#./#####/...#./...#./...#.",
	"5": "#####/#..../####./....#/....#/#...#/.###.",
	"6": ".###./#..../#..../####./#...#/#...#/.###.",
	"7": "#####/....#/...#./...#./..#../..#../..#..",
	"8": ".###./#...#/#...#/.###./#...#/#...#/.###.",
	"9": ".###./#...#/#...#/.####/....#/....#/.###.",
	" ": ".../.../.../.../.../.../...",
	".": "././././././#",
	",": "../../../../../.#/.#/#.",
	":": "././#/./#/./.",
	"!": "#/#/#/#/#/./#",
	"?": ".###./#...#/....#/...#./..#../...../..#..",
	"'": "#/#/./././././",
	"-": "..../..../..../####/..../..../....",
	"+": "...../..#../..#../#####/..#../..#../.....",
	"/": "....#/...#./...#./..#../.#.../.#.../#....",
	">": "#.../##../###./####/###./##../#...",
	"<": "...#/..##/.###/####/.###/..##/...#",
	"(": ".#/#./#./#./#./#./.#",
	")": "#./.#/.#/.#/.#/.#/#.",
	"$": "..#../.####/#.#../.###./..#.#/####./..#..",
	"€": "..###/.#.../####./.#.../####./.#.../..###",
	"£": "..##./.#..#/.#.../###../.#.../.#.../#####",
	"¥": "#...#/.#.#./#####/..#../#####/..#../..#..",
	"%": "##..#/##.#./..#../..#../..#../.#.##/#..##",
}

static var _font: FontFile


static func get_font() -> FontFile:
	if _font == null:
		_font = _build()
	return _font


static func supports(text: String) -> bool:
	for character in text.to_upper():
		if character != "\n" and not GLYPHS.has(character):
			return false
	return true


static func clear() -> void:
	_font = null


static func _build() -> FontFile:
	var cell := Vector2i(6, SIZE + 1)
	var atlas := Image.create(cell.x * GLYPHS.size(), cell.y, false, Image.FORMAT_RGBA8)
	atlas.fill(Color(1, 1, 1, 0))
	var font := FontFile.new()
	font.antialiasing = TextServer.FONT_ANTIALIASING_NONE
	font.hinting = TextServer.HINTING_NONE
	font.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
	font.allow_system_fallback = false
	font.fixed_size = SIZE
	font.fixed_size_scale_mode = TextServer.FIXED_SIZE_SCALE_ENABLED
	font.set_cache_ascent(0, SIZE, ASCENT)
	font.set_cache_descent(0, SIZE, SIZE - ASCENT)

	var sheet := Vector2i(SIZE, 0)
	var column := 0
	var placed: Array[Dictionary] = []
	for character: String in GLYPHS:
		var rows: PackedStringArray = GLYPHS[character].split("/")
		var width := rows[0].length()
		for y in mini(rows.size(), SIZE):
			for x in rows[y].length():
				if rows[y][x] == "#":
					atlas.set_pixel(column + x, y, Color.WHITE)
		placed.append({"code": character.unicode_at(0), "rect": Rect2(column, 0, width, SIZE)})
		if character != character.to_lower():
			placed.append({"code": character.to_lower().unicode_at(0), "rect": Rect2(column, 0, width, SIZE)})
		column += cell.x
	font.set_texture_image(0, sheet, 0, atlas)
	for glyph in placed:
		var rect: Rect2 = glyph.rect
		font.set_glyph_advance(0, SIZE, glyph.code, Vector2(rect.size.x + 1, 0))
		font.set_glyph_offset(0, sheet, glyph.code, Vector2(0, -ASCENT))
		font.set_glyph_size(0, sheet, glyph.code, rect.size)
		font.set_glyph_uv_rect(0, sheet, glyph.code, rect)
		font.set_glyph_texture_idx(0, sheet, glyph.code, 0)
	return font
