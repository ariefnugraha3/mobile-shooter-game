class_name Ticket
extends Control

# one order on the rail. its lowest part goes on the plate first

const WIDE := 80
const DOT := 4
const ROW := 18
const HEAD := 13
const FOOT := 5
const LONGEST := HEAD + FOOT + 7 * ROW
const PAPER := Color("efe6ce")
const GOLD := Color("f7cf5a")
const DONE := Color("a9d08a")
const ARROW := ["#...", "##..", "###.", "##..", "#..."]

var _guest: Kitchen.Guest
var _matched := 0
var _bar := 0
var _is_ready := false
var _drop := 0.0
var _rest := 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Vector2(WIDE, HEAD + FOOT)


# matched is -1 when the plate holds something else
func show_order(guest: Kitchen.Guest, matched: int, delta: float) -> void:
	if guest and guest.mood > Kitchen.Mood.WAITING:
		guest = null
	visible = guest != null
	if guest == null:
		_guest = null
		return
	var bar := ceili(guest.patience * (WIDE - 8))
	if guest != _guest:
		_drop = 1.0
	_drop = maxf(_drop - delta * 5.0, 0.0)
	# shakes when its guest is about to leave
	var shake := roundf(sin(guest.clock * 40.0) * 1.4) if guest.patience < 0.28 else 0.0
	pivot_offset = Vector2(WIDE * 0.5, 0)
	position.y = -roundf(_drop * 40.0)
	rotation = 0.0
	position.x = _rest + shake
	if guest != _guest or matched != _matched or bar != _bar:
		_guest = guest
		_matched = matched
		_bar = bar
		_is_ready = matched == guest.order.size()
		size.y = HEAD + FOOT + guest.order.size() * ROW
		queue_redraw()


func rest_at(x: float) -> void:
	_rest = x
	position.x = x


func is_ready() -> bool:
	return _is_ready and visible


func _draw() -> void:
	if _guest == null:
		return
	var paper := DONE if _is_ready else (GOLD if _guest.is_vip else PAPER)
	draw_rect(Rect2(Vector2(2, 2), size), UiStyle.BEZEL)
	draw_rect(Rect2(Vector2.ZERO, size), paper)
	# held by a clip
	draw_rect(Rect2(WIDE * 0.5 - 8, -4, 16, 6), UiStyle.EDGE)
	draw_rect(Rect2(4, 5, WIDE - 8, 5), UiStyle.BEZEL)
	var tone := Color("4da04a") if _guest.patience > 0.55 else (Color("e0952a") if _guest.patience > 0.28 else UiStyle.RED)
	draw_rect(Rect2(4, 5, _bar, 5), tone)
	var count := _guest.order.size()
	for i in count:
		var top := HEAD + (count - 1 - i) * ROW
		var part := _guest.order[i]
		if i < _matched:
			draw_rect(Rect2(0, top, WIDE, ROW), DONE)
		PipRow.stamp(self, Parts.ICONS[part], Vector2(18, top + 1), DOT,
				{"#": Parts.COLORS[part], "o": Parts.DARK, "w": Parts.LIGHT}, Vector2.ZERO, 1.0)
		if i == _matched:
			PipRow.stamp(self, ARROW, Vector2(4, top + 4), 2, {"#": UiStyle.BEZEL})
