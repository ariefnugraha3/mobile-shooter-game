class_name Awning
extends Control

# the edge of the truck's roof with the rail that holds the tickets

const RAIL := 3
const STRIPE := 24
const SCALLOP := 8
const RED := Color("a03c34")
const CREAM := Color("cbbf9f")


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)


func _draw() -> void:
	var tall := size.y - RAIL
	if tall >= SCALLOP * 2:
		var count := ceili(size.x / STRIPE) + 1
		var from := roundf((size.x - count * STRIPE) * 0.5)
		for i in count:
			var tone := RED if i % 2 else CREAM
			var x := from + i * STRIPE
			draw_rect(Rect2(x, 0, STRIPE, tall - SCALLOP), tone)
			draw_rect(Rect2(x, tall - SCALLOP, STRIPE, 4), tone.darkened(0.12))
			draw_rect(Rect2(x + 4, tall - SCALLOP + 4, STRIPE - 8, 4), tone.darkened(0.12))
	draw_rect(Rect2(0, tall, size.x, RAIL), UiStyle.EDGE)
