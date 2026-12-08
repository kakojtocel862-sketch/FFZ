extends CanvasLayer
class_name Hud

const CrosshairScript = preload("res://scripts/crosshair.gd")

signal start_pressed
signal resume_pressed
signal restart_pressed
signal menu_pressed
signal quit_pressed
signal next_wave_pressed
signal shop_buy(id: String)

var sens_slider: HSlider
var fov_slider: HSlider
var vol_slider: HSlider

var root: Control
var health_fill: ColorRect
var armor_fill: ColorRect
var stamina_fill: ColorRect
var hp_label: Label
var ammo_label: Label
var weapon_label: Label
var nade_label: Label
var reload_label: Label
var wave_label: Label
var remain_label: Label
var kills_label: Label
var cash_label: Label
var crosshair: Control
var hitmarker: Label
var vignette: ColorRect
var banner_box: VBoxContainer
var banner_title: Label
var banner_sub: Label
var feed: VBoxContainer
var toast_label: Label
var boss_box: Control
var boss_fill: ColorRect
var boss_name: Label

var menu_root: Control
var pause_root: Control
var over_root: Control
var shop_root: Control
var shop_cash: Label
var shop_wave: Label
var shop_items: VBoxContainer
var over_stats: Label
var help_label: Label
var banner_tween: Tween
var hit_tween: Tween
var vignette_tween: Tween
var toast_tween: Tween

func _ready() -> void:
	layer = 10
	root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	_build_hud()
	_build_menus()

func _place(c: Control, preset: int, l: float, t: float, r: float, b: float) -> void:
	c.set_anchors_preset(preset)
	c.offset_left = l
	c.offset_top = t
	c.offset_right = r
	c.offset_bottom = b
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE

func _label(parent: Control, text: String, size: int, col: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	l.add_theme_constant_override("outline_size", 4)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l

func _bar(parent: Control, pos: Vector2, sz: Vector2, col: Color, bg: Color) -> ColorRect:
	var holder := Control.new()
	holder.position = pos
	holder.size = sz
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(holder)
	var back := ColorRect.new()
	back.color = bg
	back.size = sz
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(back)
	var fill := ColorRect.new()
	fill.color = col
	fill.size = sz
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(fill)
	return fill

func _build_hud() -> void:
	var left := Control.new()
	_place(left, Control.PRESET_BOTTOM_LEFT, 24, -168, 340, -24)
	root.add_child(left)
	hp_label = _label(left, "100", 28, Color(0.9, 0.95, 0.9))
	hp_label.position = Vector2(0, 0)
	hp_label.size = Vector2(240, 34)
	health_fill = _bar(left, Vector2(0, 38), Vector2(240, 16), Color(0.85, 0.2, 0.2), Color(0, 0, 0, 0.55))
	armor_fill = _bar(left, Vector2(0, 60), Vector2(200, 8), Color(0.3, 0.6, 1.0), Color(0, 0, 0, 0.55))
	stamina_fill = _bar(left, Vector2(0, 76), Vector2(200, 6), Color(0.95, 0.85, 0.3), Color(0, 0, 0, 0.55))

	var right := Control.new()
	_place(right, Control.PRESET_BOTTOM_RIGHT, -340, -196, -24, -24)
	root.add_child(right)
	weapon_label = _label(right, "M1911", 20, Color(0.8, 0.85, 0.9))
	weapon_label.position = Vector2(0, 0)
	weapon_label.size = Vector2(316, 26)
	weapon_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	ammo_label = _label(right, "12 / 96", 46, Color(1, 1, 1))
	ammo_label.position = Vector2(0, 26)
	ammo_label.size = Vector2(316, 58)
	ammo_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	nade_label = _label(right, "NADES 3", 18, Color(0.85, 0.8, 0.6))
	nade_label.position = Vector2(0, 90)
	nade_label.size = Vector2(316, 24)
	nade_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	reload_label = _label(right, "RELOADING", 18, Color(1, 0.8, 0.3))
	reload_label.position = Vector2(0, 116)
	reload_label.size = Vector2(316, 24)
	reload_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	reload_label.visible = false

	var tl := Control.new()
	_place(tl, Control.PRESET_TOP_LEFT, 24, 20, 380, 190)
	root.add_child(tl)
	wave_label = _label(tl, "WAVE 1", 34, Color(1, 0.55, 0.25))
	wave_label.position = Vector2(0, 0)
	wave_label.size = Vector2(340, 42)
	remain_label = _label(tl, "REMAINING 0", 18, Color(0.85, 0.85, 0.85))
	remain_label.position = Vector2(0, 46)
	remain_label.size = Vector2(320, 24)
	kills_label = _label(tl, "KILLS 0", 18, Color(0.85, 0.85, 0.85))
	kills_label.position = Vector2(0, 70)
	kills_label.size = Vector2(320, 24)
	cash_label = _label(tl, "$0", 24, Color(0.95, 0.8, 0.3))
	cash_label.position = Vector2(0, 98)
	cash_label.size = Vector2(320, 30)

	feed = VBoxContainer.new()
	_place(feed, Control.PRESET_TOP_RIGHT, -400, 20, -24, 300)
	feed.alignment = BoxContainer.ALIGNMENT_BEGIN
	feed.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(feed)

	crosshair = CrosshairScript.new()
	_place(crosshair, Control.PRESET_CENTER, -40, -40, 40, 40)
	root.add_child(crosshair)

	hitmarker = _label(root, "✕", 42, Color(1, 1, 1))
	_place(hitmarker, Control.PRESET_CENTER, -30, -30, 30, 30)
	hitmarker.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hitmarker.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hitmarker.modulate.a = 0.0

	banner_box = VBoxContainer.new()
	_place(banner_box, Control.PRESET_CENTER_TOP, -340, 40, 340, 160)
	banner_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(banner_box)
	banner_title = _label(banner_box, "", 52, Color(1, 0.65, 0.3))
	banner_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner_sub = _label(banner_box, "", 20, Color(0.9, 0.9, 0.9))
	banner_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner_box.modulate.a = 0.0

	boss_box = Control.new()
	_place(boss_box, Control.PRESET_CENTER_TOP, -260, 168, 260, 220)
	root.add_child(boss_box)
	boss_name = _label(boss_box, "ABOMINATION", 18, Color(1, 0.4, 0.35))
	boss_name.position = Vector2(0, 0)
	boss_name.size = Vector2(520, 24)
	boss_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	boss_fill = _bar(boss_box, Vector2(60, 28), Vector2(400, 12), Color(0.85, 0.15, 0.15), Color(0, 0, 0, 0.6))
	boss_box.visible = false

	vignette = ColorRect.new()
	vignette.set_anchors_preset(Control.PRESET_FULL_RECT)
	vignette.color = Color(0.7, 0.0, 0.0, 0.0)
	vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(vignette)

	toast_label = _label(root, "", 24, Color(1, 0.9, 0.5))
	_place(toast_label, Control.PRESET_CENTER_BOTTOM, -300, -150, 300, -110)
	toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_label.modulate.a = 0.0

func _btn_style(bg: Color, border: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.border_width_left = 2
	sb.border_width_top = 2
	sb.border_width_right = 2
	sb.border_width_bottom = 2
	sb.corner_radius_top_left = 6
	sb.corner_radius_top_right = 6
	sb.corner_radius_bottom_left = 6
	sb.corner_radius_bottom_right = 6
	return sb

func _button(parent: Control, text: String, cb: Callable, accent: Color = Color(1, 0.55, 0.25)) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, 48)
	b.add_theme_font_size_override("font_size", 19)
	b.add_theme_color_override("font_color", Color(0.95, 0.95, 0.95))
	b.add_theme_color_override("font_hover_color", Color(1, 1, 1))
	b.add_theme_stylebox_override("normal", _btn_style(Color(0.1, 0.11, 0.13, 0.95), Color(accent.r, accent.g, accent.b, 0.5)))
	b.add_theme_stylebox_override("hover", _btn_style(Color(0.18, 0.13, 0.1, 0.98), accent))
	b.add_theme_stylebox_override("pressed", _btn_style(Color(accent.r, accent.g, accent.b, 0.35), accent))
	b.add_theme_stylebox_override("disabled", _btn_style(Color(0.08, 0.08, 0.09, 0.9), Color(0.25, 0.25, 0.25)))
	b.add_theme_color_override("font_disabled_color", Color(0.45, 0.45, 0.45))
	b.pressed.connect(cb)
	parent.add_child(b)
	return b

func _make_menu(title_text: String, sub_text: String) -> Array:
	var r := Control.new()
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_STOP
	r.visible = false
	root.add_child(r)
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.02, 0.02, 0.03, 0.7)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	r.add_child(dim)
	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.offset_left = -310
	panel.offset_right = 310
	panel.offset_top = -340
	panel.offset_bottom = 340
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.05, 0.055, 0.065, 0.97)
	style.border_color = Color(1, 0.45, 0.2, 0.6)
	style.border_width_left = 2
	style.border_width_top = 2
	style.border_width_right = 2
	style.border_width_bottom = 2
	style.corner_radius_top_left = 12
	style.corner_radius_top_right = 12
	style.corner_radius_bottom_left = 12
	style.corner_radius_bottom_right = 12
	panel.add_theme_stylebox_override("panel", style)
	r.add_child(panel)
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 34)
	margin.add_theme_constant_override("margin_top", 28)
	margin.add_theme_constant_override("margin_right", 34)
	margin.add_theme_constant_override("margin_bottom", 28)
	panel.add_child(margin)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	margin.add_child(vb)
	var t := _label(vb, title_text, 48, Color(1, 0.6, 0.28))
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.custom_minimum_size = Vector2(0, 58)
	var s := _label(vb, sub_text, 16, Color(0.6, 0.62, 0.68))
	s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	s.custom_minimum_size = Vector2(0, 30)
	return [r, vb]

func _slider(parent: Control, caption: String, lo: float, hi: float, step: float, val: float) -> HSlider:
	var l := _label(parent, caption, 15, Color(0.75, 0.77, 0.8))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var h := HSlider.new()
	h.min_value = lo
	h.max_value = hi
	h.step = step
	h.value = val
	h.custom_minimum_size = Vector2(0, 22)
	parent.add_child(h)
	return h

func _toggle_help() -> void:
	help_label.visible = not help_label.visible

func _build_menus() -> void:
	var m := _make_menu("FFZ", "HORDE PROTOCOL")
	menu_root = m[0]
	var mv: VBoxContainer = m[1]
	var tag := _label(mv, "Dusk. Dead city. Hold the line.", 15, Color(0.55, 0.57, 0.62))
	tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_button(mv, "START RUN", func(): start_pressed.emit())
	_button(mv, "HOW TO PLAY", _toggle_help, Color(0.5, 0.7, 0.9))
	help_label = _label(mv, "WASD move   SHIFT sprint   CTRL crouch\nLMB fire   RMB aim   R reload\n1-5 / wheel weapons   F knife   G grenade\nL flashlight   ESC pause", 14, Color(0.75, 0.8, 0.7))
	help_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	help_label.visible = false
	sens_slider = _slider(mv, "SENSITIVITY", 0.5, 4.0, 0.05, 2.0)
	fov_slider = _slider(mv, "FIELD OF VIEW", 70.0, 110.0, 1.0, 84.0)
	vol_slider = _slider(mv, "VOLUME", 0.0, 100.0, 1.0, 80.0)
	_button(mv, "QUIT", func(): quit_pressed.emit(), Color(0.7, 0.3, 0.3))

	var p := _make_menu("PAUSED", "the horde is still out there")
	pause_root = p[0]
	var pv: VBoxContainer = p[1]
	_button(pv, "RESUME", func(): resume_pressed.emit())
	_button(pv, "RESTART RUN", func(): restart_pressed.emit(), Color(0.9, 0.8, 0.3))
	_button(pv, "MAIN MENU", func(): menu_pressed.emit(), Color(0.5, 0.7, 0.9))

	var o := _make_menu("YOU DIED", "the city claimed another")
	over_root = o[0]
	var ov: VBoxContainer = o[1]
	over_stats = _label(ov, "", 18, Color(0.85, 0.85, 0.85))
	over_stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	over_stats.custom_minimum_size = Vector2(0, 90)
	_button(ov, "RETRY", func(): restart_pressed.emit())
	_button(ov, "MAIN MENU", func(): menu_pressed.emit(), Color(0.5, 0.7, 0.9))

	var sh := _make_menu("WAVE CLEARED", "spend it before the next one")
	shop_root = sh[0]
	var shv: VBoxContainer = sh[1]
	shop_wave = _label(shv, "", 16, Color(0.7, 0.72, 0.78))
	shop_wave.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	shop_cash = _label(shv, "$0", 30, Color(0.95, 0.8, 0.3))
	shop_cash.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	shop_items = VBoxContainer.new()
	shop_items.add_theme_constant_override("separation", 6)
	shv.add_child(shop_items)
	_button(shv, "START NEXT WAVE", func(): next_wave_pressed.emit(), Color(0.4, 0.9, 0.45))

func _hide_all() -> void:
	menu_root.visible = false
	pause_root.visible = false
	over_root.visible = false
	shop_root.visible = false

func show_main_menu() -> void:
	_hide_all()
	menu_root.visible = true

func hide_menus() -> void:
	_hide_all()

func show_pause() -> void:
	_hide_all()
	pause_root.visible = true

func show_gameover(kills: int, score: int, wave: int) -> void:
	_hide_all()
	over_root.visible = true
	over_stats.text = "WAVE REACHED   %d\nKILLS   %d\nSCORE   %d" % [wave, kills, score]

func show_shop(cash: int, items: Array, wave: int) -> void:
	_hide_all()
	shop_root.visible = true
	shop_wave.text = "CLEARED WAVE %d" % wave
	shop_cash.text = "$%d" % cash
	for c in shop_items.get_children():
		c.queue_free()
	for item in items:
		var b := Button.new()
		b.text = "%s   $%d" % [String(item.label), int(item.cost)]
		b.custom_minimum_size = Vector2(0, 42)
		b.add_theme_font_size_override("font_size", 15)
		b.add_theme_stylebox_override("normal", _btn_style(Color(0.1, 0.11, 0.13, 0.95), Color(0.4, 0.5, 0.4, 0.5)))
		b.add_theme_stylebox_override("hover", _btn_style(Color(0.16, 0.15, 0.1, 0.98), Color(0.95, 0.8, 0.3)))
		b.add_theme_stylebox_override("pressed", _btn_style(Color(0.3, 0.25, 0.1, 0.9), Color(0.95, 0.8, 0.3)))
		b.add_theme_stylebox_override("disabled", _btn_style(Color(0.08, 0.08, 0.09, 0.9), Color(0.25, 0.25, 0.25)))
		b.add_theme_color_override("font_disabled_color", Color(0.45, 0.45, 0.45))
		b.disabled = not bool(item.enabled) or int(item.cost) > cash
		b.pressed.connect(_on_buy.bind(String(item.id)))
		shop_items.add_child(b)

func _on_buy(id: String) -> void:
	shop_buy.emit(id)

func set_health(h: float, max_h: float, armor: float) -> void:
	var ratio := clampf(h / maxf(1.0, max_h), 0.0, 1.0)
	health_fill.size = Vector2(240.0 * ratio, 16.0)
	health_fill.color = Color(0.85, 0.18, 0.18) if ratio < 0.3 else Color(0.25, 0.7, 0.3)
	hp_label.text = str(int(ceil(h)))
	hp_label.add_theme_color_override("font_color", Color(1, 0.3, 0.3) if ratio < 0.3 else Color(0.9, 0.95, 0.9))
	armor_fill.size = Vector2(200.0 * clampf(armor / 100.0, 0.0, 1.0), 8.0)

func set_stamina(s: float) -> void:
	stamina_fill.size = Vector2(200.0 * clampf(s / 100.0, 0.0, 1.0), 6.0)

func set_weapon(wname: String, mag: int, reserve: int, nades: int) -> void:
	weapon_label.text = wname.to_upper()
	ammo_label.text = "%d / %d" % [mag, reserve]
	ammo_label.add_theme_color_override("font_color", Color(1, 0.45, 0.35) if mag <= 0 else Color(1, 1, 1))
	nade_label.text = "NADES %d" % nades
	reload_label.visible = false

func set_reloading(v: bool) -> void:
	reload_label.visible = v

func set_crosshair(spread: float, ads_on: bool) -> void:
	crosshair.set_spread(clampf(spread, 2.0, 40.0))
	crosshair.visible = not ads_on

func show_hit(headshot: bool) -> void:
	hitmarker.add_theme_color_override("font_color", Color(1, 0.85, 0.3) if headshot else Color(1, 1, 1))
	hitmarker.modulate.a = 1.0
	if hit_tween != null and hit_tween.is_valid():
		hit_tween.kill()
	hit_tween = create_tween()
	hit_tween.tween_interval(0.05)
	hit_tween.tween_property(hitmarker, "modulate:a", 0.0, 0.22)

func damage_flash() -> void:
	vignette.color = Color(0.7, 0.0, 0.0, 0.45)
	if vignette_tween != null and vignette_tween.is_valid():
		vignette_tween.kill()
	vignette_tween = create_tween()
	vignette_tween.tween_property(vignette, "color:a", 0.0, 0.55)

func toast(text: String) -> void:
	toast_label.text = text
	toast_label.modulate.a = 1.0
	if toast_tween != null and toast_tween.is_valid():
		toast_tween.kill()
	toast_tween = create_tween()
	toast_tween.tween_interval(1.1)
	toast_tween.tween_property(toast_label, "modulate:a", 0.0, 0.5)

func set_stats(wave: int, remaining: int, kills: int, score: int, cash: int) -> void:
	wave_label.text = "WAVE %d" % wave
	remain_label.text = "REMAINING %d" % remaining
	kills_label.text = "KILLS %d" % kills
	cash_label.text = "$%d" % cash

func show_banner(title_text: String, sub_text: String) -> void:
	banner_title.text = title_text
	banner_sub.text = sub_text
	if banner_tween != null and banner_tween.is_valid():
		banner_tween.kill()
	banner_box.modulate.a = 0.0
	banner_tween = create_tween()
	banner_tween.tween_property(banner_box, "modulate:a", 1.0, 0.25)
	banner_tween.tween_interval(1.6)
	banner_tween.tween_property(banner_box, "modulate:a", 0.0, 0.6)

func kill_feed(text: String) -> void:
	var l := _label(feed, text, 15, Color(0.95, 0.85, 0.65))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var tw := create_tween()
	tw.tween_interval(2.2)
	tw.tween_property(l, "modulate:a", 0.0, 0.5)
	tw.tween_callback(l.queue_free)

func set_boss(ratio: float, boss_name_text: String) -> void:
	boss_box.visible = true
	boss_name.text = boss_name_text
	boss_fill.size = Vector2(400.0 * clampf(ratio, 0.0, 1.0), 12.0)

func hide_boss() -> void:
	boss_box.visible = false
