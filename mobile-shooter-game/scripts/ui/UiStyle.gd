class_name UiStyle
extends RefCounted

# channels sit on 15 bit steps so flat areas do not pick up the screen dither
const BODY := Color("212931")
const RECESS := Color("292931")
const BEZEL := Color("101019")
const EDGE := Color("42424a")
const KNOB := Color("3a3a42")
const INK := Color("efe6ce")
const INK_DIM := Color("a5a5ad")
const AMBER := Color("efb53a")
const RED := Color("e65231")


static func box(color: Color, radius := 0, border := 0, border_color := EDGE) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(radius)
	style.set_border_width_all(border)
	style.border_color = border_color
	return style


static func padded(style: StyleBoxFlat, x: float, y: float) -> StyleBoxFlat:
	style.content_margin_left = x
	style.content_margin_right = x
	style.content_margin_top = y
	style.content_margin_bottom = y
	return style


# hard-edged block for the ps1 picture, the lower edge reads as thickness
static func block(color: Color, edge: Color, thickness := 1, lift := 0) -> StyleBoxFlat:
	var style := box(color, 0, thickness, edge)
	style.border_width_bottom = thickness + lift
	style.anti_aliasing = false
	return style


# pixel text for the ps1 picture, `scale` is picture pixels per font pixel
static func label(text: String, scale: int, color := INK) -> Label:
	var node := Label.new()
	node.text = text
	node.add_theme_font_override("font", PixelFont.get_font())
	node.add_theme_font_size_override("font_size", PixelFont.SIZE * scale)
	node.add_theme_constant_override("line_spacing", scale * 2)
	node.add_theme_color_override("font_color", color)
	node.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	node.add_theme_constant_override("shadow_offset_x", scale)
	node.add_theme_constant_override("shadow_offset_y", scale)
	node.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return node


# bold lettering as printed on the shell, slanted for the logo
static func print_font(slant: float, spacing: int) -> FontVariation:
	var font := FontVariation.new()
	font.base_font = ThemeDB.fallback_font
	font.variation_embolden = 0.7
	font.variation_transform = Transform2D(Vector2(1, 0), Vector2(slant, 1), Vector2.ZERO)
	font.spacing_glyph = spacing
	return font


static func button(text: String, scale: int, face := AMBER, ink := BEZEL) -> TapButton:
	var node := TapButton.new()
	node.text = text
	node.focus_mode = Control.FOCUS_NONE
	node.add_theme_font_override("font", PixelFont.get_font())
	node.add_theme_font_size_override("font_size", PixelFont.SIZE * scale)
	for state: String in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
		node.add_theme_color_override(state, ink)
	node.add_theme_stylebox_override("normal", padded(block(face, face.darkened(0.45), 1, 2), 14, 6))
	node.add_theme_stylebox_override("hover", padded(block(face.lightened(0.15), face.darkened(0.45), 1, 2), 14, 6))
	node.add_theme_stylebox_override("pressed", padded(block(face.darkened(0.15), face.darkened(0.45), 1), 14, 6))
	return node
