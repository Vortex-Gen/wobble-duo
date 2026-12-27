extends CanvasLayer

signal reset_requested
signal cam_cycle_requested
signal shake_toggled(enabled: bool)

var steer_left: bool = false
var steer_right: bool = false
var gas_held: bool = false
var brake_held: bool = false
var tilt_enabled: bool = false
var shake_enabled: bool = true
var _info_lbl: Label
var _done_panel: PanelContainer
var _done_lbl: Label
var _tilt_btn: Button
var _cam_btn: Button
var _shk_btn: Button

func _ready() -> void:
  var root := Control.new()
  root.set_anchors_preset(Control.PRESET_FULL_RECT)
  root.mouse_filter = Control.MOUSE_FILTER_IGNORE
  add_child(root)
  _build_top_bar(root)
  _build_touch_controls(root)
  _build_done_panel(root)

func _pill_style(bg: Color, border: Color, rad: int = 16) -> StyleBoxFlat:
  var sb := StyleBoxFlat.new()
  sb.bg_color = bg; sb.border_color = border
  sb.set_border_width_all(3); sb.set_corner_radius_all(rad)
  return sb

func _style_btn(b: Button, bg: Color, bd: Color, fsz: int = 22) -> void:
  b.focus_mode = Control.FOCUS_NONE
  b.add_theme_font_size_override("font_size", fsz)
  b.add_theme_color_override("font_color", Color.WHITE)
  b.add_theme_stylebox_override("normal", _pill_style(bg, bd))
  b.add_theme_stylebox_override("hover", _pill_style(bg.lightened(0.1), bd))
  b.add_theme_stylebox_override("pressed", _pill_style(bg.darkened(0.2), Color.WHITE))

func _top_btn(txt: String, w: int, bg: Color, cb: Callable) -> Button:
  var b := Button.new()
  b.text = txt; b.custom_minimum_size = Vector2(w, 52)
  _style_btn(b, bg, Color(1, 1, 1, 0.35), 20)
  b.pressed.connect(cb)
  return b

func _build_top_bar(root: Control) -> void:
  var bar := HBoxContainer.new()
  bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
  bar.offset_left = 18; bar.offset_right = -18; bar.offset_top = 12; bar.offset_bottom = 68
  bar.add_theme_constant_override("separation", 10)
  root.add_child(bar)
  var pc := PanelContainer.new()
  pc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
  pc.add_theme_stylebox_override("panel", _pill_style(Color(0.06, 0.09, 0.15, 0.78), Color(1, 1, 1, 0.25)))
  bar.add_child(pc)
  _info_lbl = Label.new()
  _info_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
  _info_lbl.add_theme_font_size_override("font_size", 24)
  _info_lbl.add_theme_color_override("font_color", Color.WHITE)
  pc.add_child(_info_lbl)
  _cam_btn = _top_btn("CAM: CHASE", 150, Color(0.14, 0.28, 0.45, 0.85), func(): cam_cycle_requested.emit())
  _tilt_btn = _top_btn("TILT: OFF", 136, Color(0.18, 0.22, 0.30, 0.85), _on_tilt_btn)
  _shk_btn = _top_btn("SHAKE: ON", 142, Color(0.18, 0.35, 0.25, 0.85), _on_shake_btn)
  var rst := _top_btn("RESET", 112, Color(0.58, 0.18, 0.16, 0.90), func(): reset_requested.emit())
  for b in [_cam_btn, _tilt_btn, _shk_btn, rst]: bar.add_child(b)

func _on_tilt_btn() -> void:
  tilt_enabled = not tilt_enabled
  _tilt_btn.text = "TILT: ON" if tilt_enabled else "TILT: OFF"

func _on_shake_btn() -> void:
  shake_enabled = not shake_enabled
  _shk_btn.text = "SHAKE: ON" if shake_enabled else "SHAKE: OFF"
  shake_toggled.emit(shake_enabled)

func set_cam_label(m: String) -> void:
  if _cam_btn: _cam_btn.text = "CAM: " + m

func _hold_btn(txt: String, pos: Vector2, sz: Vector2, bg: Color, bd: Color, cb: Callable) -> Button:
  var b := Button.new()
  b.text = txt; b.position = pos; b.size = sz
  b.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS
  _style_btn(b, bg, bd, 28)
  b.button_down.connect(func(): cb.call(true))
  b.button_up.connect(func(): cb.call(false))
  return b

func _build_touch_controls(root: Control) -> void:
  var bl := Control.new(); bl.set_anchors_preset(Control.PRESET_BOTTOM_LEFT); bl.mouse_filter = Control.MOUSE_FILTER_IGNORE; root.add_child(bl)
  bl.add_child(_hold_btn("<", Vector2(22, -142), Vector2(128, 118), Color(0.10, 0.16, 0.26, 0.80), Color(0.35, 0.68, 0.96), func(v: bool): steer_left = v))
  bl.add_child(_hold_btn(">", Vector2(168, -142), Vector2(128, 118), Color(0.10, 0.16, 0.26, 0.80), Color(0.35, 0.68, 0.96), func(v: bool): steer_right = v))
  var br := Control.new(); br.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT); br.mouse_filter = Control.MOUSE_FILTER_IGNORE; root.add_child(br)
  br.add_child(_hold_btn("BRAKE", Vector2(-322, -142), Vector2(138, 118), Color(0.58, 0.12, 0.14, 0.85), Color(0.98, 0.36, 0.36), func(v: bool): brake_held = v))
  br.add_child(_hold_btn("GAS", Vector2(-166, -142), Vector2(144, 118), Color(0.10, 0.46, 0.26, 0.85), Color(0.28, 0.90, 0.52), func(v: bool): gas_held = v))

func _build_done_panel(root: Control) -> void:
  _done_panel = PanelContainer.new(); _done_panel.set_anchors_preset(Control.PRESET_CENTER)
  _done_panel.offset_left = -240; _done_panel.offset_right = 240; _done_panel.offset_top = -130; _done_panel.offset_bottom = 130; _done_panel.visible = false
  _done_panel.add_theme_stylebox_override("panel", _pill_style(Color(0.06, 0.09, 0.15, 0.92), Color(0.96, 0.68, 0.18), 20))
  root.add_child(_done_panel)
  var vb := VBoxContainer.new(); vb.add_theme_constant_override("separation", 18); _done_panel.add_child(vb)
  _done_lbl = Label.new(); _done_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; _done_lbl.add_theme_font_size_override("font_size", 28); vb.add_child(_done_lbl)
  var again := Button.new(); again.text = "ONE MORE TRY"; again.custom_minimum_size = Vector2(280, 70)
  _style_btn(again, Color(0.12, 0.50, 0.28), Color(0.32, 0.92, 0.55), 26)
  again.pressed.connect(func(): reset_requested.emit()); vb.add_child(again)

func update_hud(kmh: float, cargo: int, dist: float, goal: float) -> void:
  _info_lbl.text = "  %d km/h   |   Cargo: %d/5   |   %d / %dm" % [int(kmh), cargo, int(clampf(dist, 0.0, goal)), int(goal)]

func show_finished(cargo: int, secs: float) -> void:
  _done_lbl.text = "DELIVERED!\nCargo Saved: %d/5\nTime: %.1fs" % [cargo, secs]
  _done_panel.visible = true

func hide_finished() -> void: _done_panel.visible = false
