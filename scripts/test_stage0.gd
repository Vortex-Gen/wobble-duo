extends Control

var tap_count: int = 0
var _info_label: Label
var _status_label: Label

func _ready() -> void:
  var bg := ColorRect.new()
  bg.color = Color(0.06, 0.09, 0.16, 1.0)
  bg.set_anchors_preset(Control.PRESET_FULL_RECT)
  add_child(bg)
  var center := CenterContainer.new()
  center.set_anchors_preset(Control.PRESET_FULL_RECT)
  add_child(center)
  var box := VBoxContainer.new()
  box.add_theme_constant_override("separation", 18)
  center.add_child(box)
  var title := Label.new()
  title.text = "WOBBLE DUO - STAGE 0"
  title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
  title.add_theme_font_size_override("font_size", 38)
  box.add_child(title)
  _info_label = Label.new()
  _info_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
  _info_label.add_theme_font_size_override("font_size", 22)
  box.add_child(_info_label)
  var btn := Button.new()
  btn.name = "TapButton"
  btn.text = "TAP TO TEST + VIBRATE"
  btn.custom_minimum_size = Vector2(360, 88)
  btn.add_theme_font_size_override("font_size", 24)
  btn.pressed.connect(_on_tap_pressed)
  box.add_child(btn)
  _status_label = Label.new()
  _status_label.text = "Taps: 0"
  _status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
  _status_label.add_theme_font_size_override("font_size", 26)
  box.add_child(_status_label)

func _process(_delta: float) -> void:
  var ver: String = Engine.get_version_info().get("string", "?")
  var sz: Vector2 = get_viewport_rect().size
  _info_label.text = "Godot %s | FPS: %d | %dx%d" % [
    ver, int(Engine.get_frames_per_second()), int(sz.x), int(sz.y)
  ]

func _on_tap_pressed() -> void:
  tap_count += 1
  if _status_label != null:
    _status_label.text = "Taps: %d (OK!)" % tap_count
  Input.vibrate_handheld(40)
