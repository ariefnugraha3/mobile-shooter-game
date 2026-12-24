class_name DrumPad
extends ControlPad

# four drums side by side, each right below its lane in the picture

signal struck(column: int)

const COLORS := [Color("dc4a38"), Color("3f86d8"), Color("f0bc34"), Color("46ab5c")]
const KEYS := [KEY_D, KEY_F, KEY_J, KEY_K]
const HEIGHT := 0.535

var drums: Array[DrumHead] = []


func _init() -> void:
	super()
	for i in KEYS.size():
		var drum := DrumHead.new(i, COLORS[i], KEYS[i])
		drum.struck.connect(func() -> void: struck.emit(i))
		drums.append(drum)
		parts.append(drum)
		add_child(drum)
	resized.connect(_arrange)


func paint(skin: Dictionary) -> void:
	drums[0].paint(skin.left)
	drums[1].paint(skin.left)
	drums[2].paint(skin.right)
	drums[3].paint(skin.right)


# a quarter of the deck belongs to each, nobody aims while looking up
func press(_index: int, at: Vector2) -> void:
	drums[clampi(int(at.x / size.x * drums.size()), 0, drums.size() - 1)].strike()


func _arrange() -> void:
	for i in drums.size():
		drums[i].position = Vector2(size.x * (i + 0.5) / drums.size(), size.y * HEIGHT) - drums[i].size * 0.5
