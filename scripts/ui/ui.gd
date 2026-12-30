class_name Ui
## Shared UI style: night blue, parchment, gold.

const NIGHT := Color("1b1730")
const GOLD := Color("f2b84b")
const PAPER := Color("f3e6c8")
const MOSS := Color("5f9e4f")
const VIOLET := Color("b65cff")
const DIM := Color("8c84a8")
const CLS_COL := [Color("8fd16a"), Color("f2b84b"), Color("7fd8ff")]
const CLS_NAME := ["Archers", "Knights", "Mages"]

## Low graphics render the 3D world at 70 % resolution; the UI stays sharp.
static func apply_quality(vp: Viewport) -> void:
	vp.scaling_3d_scale = 1.0 if SaveGame.fancy else 0.7
	vp.msaa_3d = Viewport.MSAA_2X if SaveGame.fancy else Viewport.MSAA_DISABLED

## Translates a text. The English original is the key, other languages live in locale/*.po.
static func t(text: String) -> String:
	return TranslationServer.translate(text)

static func theme() -> Theme:
	var t := Theme.new()
	t.default_font = preload("res://assets/fonts/lilita_one_regular.ttf")
	t.default_font_size = 30
	t.set_color("font_color", "Label", PAPER)
	t.set_color("font_outline_color", "Label", NIGHT)
	t.set_constant("outline_size", "Label", 8)
	for s in [["normal", GOLD, 0], ["hover", GOLD.lightened(0.1), 0], ["pressed", GOLD.darkened(0.15), 4], ["disabled", Color("4a4462"), 0]]:
		t.set_stylebox(s[0], "Button", box(s[1], 18, Color("8a5a1c") if s[0] != "disabled" else Color("2f2a45"), s[2]))
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]: t.set_color(c, "Button", NIGHT)
	t.set_color("font_disabled_color", "Button", DIM)
	t.set_stylebox("panel", "PanelContainer", panel_box())
	return t

static func box(col: Color, radius: int, edge: Color, push := 0) -> StyleBoxFlat:
	var b := StyleBoxFlat.new()
	b.bg_color = col
	b.set_corner_radius_all(radius)
	b.border_color = edge
	b.border_width_bottom = 7 - push
	b.content_margin_left = 24; b.content_margin_right = 24
	b.content_margin_top = 14 + push; b.content_margin_bottom = 18 - push
	return b

static func panel_box() -> StyleBoxFlat:
	var b := StyleBoxFlat.new()
	b.bg_color = Color(NIGHT, 0.95)
	b.set_corner_radius_all(26)
	b.set_border_width_all(4)
	b.border_color = GOLD
	b.set_content_margin_all(34)
	return b

static func label(text: String, size := 30, col := PAPER, center := false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if center: l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l

static func button(text: String, action: Callable, size := 34) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_size_override("font_size", size)
	b.pressed.connect(func():
		Audio.play("click")
		action.call())
	return b

## Three stars in a row, the first n of them golden. Drawn, because the font has none. The number can be changed with the meta "lit".
static func stars(n: int, size: float) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(size * 3.3, size)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.set_meta("lit", n)
	c.draw.connect(func():
		for k in 3:
			var mid := Vector2(size * (0.5 + k * 1.15), size * 0.52)
			for layer in 2:
				var pts := PackedVector2Array()
				for i in 10:
					var a := -PI / 2 + i * PI / 5
					pts.append(mid + Vector2(cos(a), sin(a)) * size * (0.5 if i % 2 == 0 else 0.24) * (1.0 if layer == 0 else 0.74))
				c.draw_colored_polygon(pts, NIGHT if layer == 0 else (GOLD if k < int(c.get_meta("lit")) else Color("5a5478"))))
	return c

static func root(layer: CanvasLayer) -> Control:
	var c := Control.new()
	c.theme = theme()
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(c)
	return c

## Centered window on a dimmed background. Returns [shell, content].
static func modal(parent: Control, width := 580.0) -> Array:
	var shade := ColorRect.new()
	shade.color = Color(0.03, 0.02, 0.08, 0.72)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	parent.add_child(shade)
	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.add_child(cc)
	var p := PanelContainer.new()
	p.custom_minimum_size.x = width
	cc.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 20)
	p.add_child(v)
	return [shade, v]

## Top margin below camera cutout and status bar, in UI units
static func safe_top(node: Node) -> float:
	var win := DisplayServer.window_get_size()
	if win.y <= 0 or not OS.has_feature("mobile"): return 24.0
	return 24.0 + DisplayServer.get_display_safe_area().position.y * node.get_viewport().get_visible_rect().size.y / win.y
