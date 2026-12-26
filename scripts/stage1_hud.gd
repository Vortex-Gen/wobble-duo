extends CanvasLayer

signal reset_requested

var steer_left: bool = false
var steer_right: bool = false
var gas_held: bool = false
var brake_held: bool = false
var _info_lbl: Label
var _done_panel: PanelContainer
var _done_lbl: Label

func _ready() -> void:
  var root := Control.new()
  root.set_anchors_preset(Control.PRESET_FULL_RECT)
  root.mouse_filter = Control.MOUSE_FILTER_IGNORE
  add_child(root)
  _build_top_bar(root)
  _build_touch_controls(root)
  _build_done_panel(root)

func _build_top_bar(root: Control) -> void:
  var bar := HBoxContainer.new()
  bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
  bar.offset_left = 20
  bar.offset_right = -20
  bar.offset_top = 14
  bar.offset_bottom = 72
  root.add_child(bar)
  _info_lbl = Label.new()
  _info_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
  _info_lbl.add_theme_font_size_override("font_size", 26)
  _info_lbl.add_theme_color_override("font_color", Color.WHITE)
  _info_lbl.add_theme_color_override("font_outline_color", Color.BLACK)
  _info_lbl.add_theme_constant_override("outline_size", 5)
  bar.add_child(_info_lbl)
  var rst := Button.new()
  rst.name = "ResetButton"
  rst.text = "RESET"
  rst.custom_minimum_size = Vector2(140, 56)
  rst.add_theme_font_size_override("font_size", 24)
  rst.pressed.connect(func(): reset_requested.emit())
  bar.add_child(rst)

func _hold_btn(txt: String, pos: Vector2, sz: Vector2, cb: Callable) -> Button:
  var b := Button.new()
  b.text = txt
  b.position = pos
  b.size = sz
  b.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS
  b.focus_mode = Control.FOCUS_NONE
  b.add_theme_font_size_override("font_size", 28)
  b.modulate = Color(1.0, 1.0, 1.0, 0.85)
  b.button_down.connect(func(): cb.call(true))
  b.button_up.connect(func(): cb.call(false))
  return b

func _build_touch_controls(root: Control) -> void:
  var bl := Control.new()
  bl.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
  bl.mouse_filter = Control.MOUSE_FILTER_IGNORE
  root.add_child(bl)
  bl.add_child(_hold_btn("<", Vector2(24, -144), Vector2(130, 120), func(v: bool): steer_left = v))
  bl.add_child(_hold_btn(">", Vector2(174, -144), Vector2(130, 120), func(v: bool): steer_right = v))
  var br := Control.new()
  br.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
  br.mouse_filter = Control.MOUSE_FILTER_IGNORE
  root.add_child(br)
  br.add_child(_hold_btn("BRAKE", Vector2(-324, -144), Vector2(136, 120), func(v: bool): brake_held = v))
  br.add_child(_hold_btn("GAS", Vector2(-168, -144), Vector2(144, 120), func(v: bool): gas_held = v))

func _build_done_panel(root: Control) -> void:
  _done_panel = PanelContainer.new()
  _done_panel.set_anchors_preset(Control.PRESET_CENTER)
  _done_panel.offset_left = -240
  _done_panel.offset_right = 240
  _done_panel.offset_top = -130
  _done_panel.offset_bottom = 130
  _done_panel.visible = false
  root.add_child(_done_panel)
  var vb := VBoxContainer.new()
  vb.add_theme_constant_override("separation", 18)
  _done_panel.add_child(vb)
  _done_lbl = Label.new()
  _done_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
  _done_lbl.add_theme_font_size_override("font_size", 28)
  vb.add_child(_done_lbl)
  var again := Button.new()
  again.text = "ONE MORE TRY"
  again.custom_minimum_size = Vector2(280, 72)
  again.add_theme_font_size_override("font_size", 26)
  again.pressed.connect(func(): reset_requested.emit())
  vb.add_child(again)

func update_hud(kmh: float, cargo: int, dist: float, goal: float) -> void:
  _info_lbl.text = "%d km/h  |  Cargo: %d/5  |  %d / %dm" % [int(kmh), cargo, int(clampf(dist, 0.0, goal)), int(goal)]

func show_finished(cargo: int, secs: float) -> void:
  _done_lbl.text = "DELIVERED!\nCargo Saved: %d/5\nTime: %.1fs" % [cargo, secs]
  _done_panel.visible = true

func hide_finished() -> void:
  _done_panel.visible = false
