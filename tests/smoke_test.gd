extends SceneTree

func _fail(msg: String) -> void:
  push_error(msg)
  printerr("FAIL: " + msg)
  quit(1)

func _initialize() -> void:
  var r = ProjectSettings.get_setting("rendering/renderer/rendering_method")
  if r != "gl_compatibility":
    _fail("Expected gl_compatibility, got: " + str(r))
    return
  if int(ProjectSettings.get_setting("physics/common/physics_ticks_per_second")) != 120:
    _fail("Physics ticks must be 120")
    return
  if not bool(ProjectSettings.get_setting("physics/common/physics_interpolation")):
    _fail("Physics interpolation must be enabled")
    return
  var packed: PackedScene = load("res://scenes/test_stage0.tscn")
  if packed == null:
    _fail("Could not load test_stage0.tscn")
    return
  var scene := packed.instantiate()
  root.add_child(scene)
  await process_frame
  scene._on_tap_pressed()
  if scene.tap_count != 1 or scene._status_label == null:
    _fail("Tap test failed")
    return
  if scene._status_label.text != "Taps: 1 (OK!)":
    _fail("Status label mismatch")
    return
  scene.queue_free()
  print("SMOKE_TEST_PASS")
  quit(0)
