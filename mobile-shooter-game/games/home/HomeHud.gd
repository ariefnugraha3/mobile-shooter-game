class_name HomeHud
extends GameHud

# the menu needs a moment to know its height
signal resized

const LOGO_STEP := 0.16
const PADDING := 8.0
const SPEAKER := ["...#.....", "..##..#..", "####...#.", "####.#.#.", "####.#.#.", "####.#.#.", "####...#.", "..##..#..", "...#....."]
const SILENT := ["...#.....", "..##.....", "####.#..#", "####.#..#", "####..##.", "####..##.", "####.#..#", "..##.#..#", "...#....."]
# the console in two colours
const CONSOLE := ["#########", "#.......#", "#.......#", "#.......#", "#.......#", "#########", "##.###o##", "#...#o###", "##.######", "#########"]

var _title: Label
var _best: Label
var _controls: Label
var _count: Label
var _menu: VBoxContainer
var _back: ColorRect
var _rows: RowMarks
var _speaker: Icon
var _splash: ColorRect
var _play: TapButton
var _no_ads: TapButton

@onready var _home: Home = owner


# small picture on a button
class Icon extends Control:
	const DOT := 2

	var rows: Array = []:
		set(value):
			rows = value
			queue_redraw()
	# the right half, for things in two colours
	var other := UiStyle.INK

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	func _draw() -> void:
		var wide: int = rows[0].length()
		# the lower edge of a button is thicker
		var from := ((size - Vector2(wide, rows.size()) * DOT) * 0.5 - Vector2(0, 1)).floor()
		for y in rows.size():
			for x in wide:
				if rows[y][x] == "#":
					draw_rect(Rect2(from + Vector2(x, y) * DOT, Vector2.ONE * DOT), UiStyle.INK if x <= wide / 2 else other)


# one mark per board while there are more than the picture shows
class RowMarks extends Control:
	const MARK := Vector2(5, 5)
	const STEP := 10

	var row := 0
	var count := 0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func show_row(to: int, of: int) -> void:
		if to != row or of != count:
			row = to
			count = of
			queue_redraw()

	func _draw() -> void:
		var from := (Vector2(0, -count * STEP) * 0.5).floor()
		draw_rect(Rect2(from - Vector2(3, 3), Vector2(MARK.x + 6, count * STEP + 1)), UiStyle.BEZEL)
		for i in count:
			draw_rect(Rect2(from + Vector2(0, i * STEP), MARK), UiStyle.AMBER if i == row else UiStyle.EDGE)


func _ready() -> void:
	var strip := _make_strip()
	var name_label := UiStyle.label("TINBOX", 2, UiStyle.AMBER)
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	strip.add_child(name_label)
	_no_ads = UiStyle.button("NO ADS", 2)
	_no_ads.touch_margin = 6.0
	for state: String in ["normal", "hover", "pressed"]:
		_no_ads.add_theme_stylebox_override(state, UiStyle.padded(UiStyle.block(UiStyle.AMBER, UiStyle.AMBER.darkened(0.45)), 7, 1))
	_no_ads.tapped.connect(_console.show_offer)
	strip.add_child(_no_ads)
	_count = UiStyle.label("", 2, UiStyle.INK_DIM)
	strip.add_child(_count)

	_make_overlay()
	_rows = RowMarks.new()
	_overlay.add_child(_rows)
	_back = ColorRect.new()
	_back.color = UiStyle.BEZEL
	_back.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.add_child(_back)
	var edge := ColorRect.new()
	edge.color = UiStyle.EDGE
	edge.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	edge.offset_bottom = 2.0
	edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_back.add_child(edge)

	_menu = _add_panel(&"shelf")
	_menu.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_menu.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_menu.offset_bottom = -PADDING
	_menu.add_theme_constant_override("separation", 5)
	_title = UiStyle.label("", 4, UiStyle.AMBER)
	_menu.add_child(_title)
	_best = UiStyle.label("", 2)
	_menu.add_child(_best)
	_controls = UiStyle.label("", 2, UiStyle.INK_DIM)
	_menu.add_child(_controls)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 8)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_menu.add_child(row)
	_speaker = _add_icon(row, _toggle_sound)
	_play = _add_action(row, "PLAY", _home.launch)
	var shell := _add_icon(row, (_console.owner as ConsoleLayout).next_skin)
	shell.other = UiStyle.AMBER
	shell.rows = CONSOLE
	_refresh_sound()
	_menu.visible = true
	_menu.resized.connect(_fit)
	_home.picked.connect(_show_game)
	_console.shop.changed.connect(func() -> void: _show_game(_home.index))
	_home.booted.connect(_end_splash)
	_fit()
	_make_splash()


# picture rows between the strip and the menu
func free_space() -> Vector2:
	return Vector2(STRIP_HEIGHT, _console.picture.size.y - _menu_height())


func toggle_sound() -> void:
	_toggle_sound()


func _process(_delta: float) -> void:
	_splash.visible = _home.is_booting
	_rows.visible = _home.can_scroll()
	_rows.show_row(_home.index / Shelf.COLUMNS, Shelf.rows(Home.games.size()))
	var free := free_space()
	_rows.position = Vector2(_console.picture.size.x - 10.0, floorf((free.y - free.x) * 0.5))


func _menu_height() -> float:
	return _menu.get_combined_minimum_size().y + PADDING * 2.0


func _fit() -> void:
	_back.offset_top = -_menu_height()
	resized.emit()


func _add_icon(row: HBoxContainer, action: Callable) -> Icon:
	var button := _add_small_button(row, "", action)
	button.custom_minimum_size = Vector2(44, 38)
	var icon := Icon.new()
	button.add_child(icon)
	return icon


func _refresh_sound() -> void:
	_speaker.rows = SILENT if _console.save.muted else SPEAKER


func _show_game(index: int) -> void:
	var game := Home.games[index]
	_title.text = game.title
	var is_locked := _home.is_locked(game)
	_best.text = "SPECIAL GAME" if is_locked else "BEST %06d" % _console.save.best_of(game.id)
	_best.add_theme_color_override("font_color", UiStyle.AMBER if game.has("is_special") else UiStyle.INK)
	# it plays its demo until it is paid for
	_play.text = "WATCH" if is_locked else "PLAY"
	_no_ads.visible = not _console.shop.is_owned
	_controls.text = game.controls
	_count.text = "%d/%d" % [index + 1, Home.games.size()]


# the letters drop in one by one
func _make_splash() -> void:
	_splash = ColorRect.new()
	_splash.color = UiStyle.BEZEL
	_splash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_splash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud.add_child(_splash)
	var letters := HBoxContainer.new()
	letters.alignment = BoxContainer.ALIGNMENT_CENTER
	letters.add_theme_constant_override("separation", 0)
	letters.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	letters.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_splash.add_child(letters)
	for i in 6:
		var letter := UiStyle.label("TINBOX"[i], 7, UiStyle.INK if i < 3 else UiStyle.AMBER)
		letter.modulate.a = 0.0
		letters.add_child(letter)
	_home.booting.connect(_drop_letters.bind(letters.get_children()))


func _drop_letters(letters: Array) -> void:
	var tween := create_tween().set_parallel()
	for i in letters.size():
		tween.tween_property(letters[i], "modulate:a", 1.0, 0.01).set_delay(0.15 + i * LOGO_STEP)


func _end_splash() -> void:
	_splash.visible = false
