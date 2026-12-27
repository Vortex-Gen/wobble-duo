extends SceneTree

func _fail(msg: String) -> void:
  push_error(msg)
  printerr("FAIL: " + msg)
  quit(1)

func _initialize() -> void:
  var r = ProjectSettings.get_setting("rendering/renderer/rendering_method")
  if r != "gl_compatibility":
    _fail("Expected gl_compatibility")
    return
  if int(ProjectSettings.get_setting("physics/common/physics_ticks_per_second")) != 120:
    _fail("Physics ticks must be 120")
    return
  if not bool(ProjectSettings.get_setting("physics/common/physics_interpolation")):
    _fail("Physics interpolation must be enabled")
    return
  var packed: PackedScene = load("res://scenes/stage1_main.tscn")
  if packed == null:
    _fail("Could not load stage1_main.tscn")
    return
  var w := packed.instantiate()
  root.add_child(w)
  await process_frame
  if w.cargo.items.size() != 5:
    _fail("Expected 5 cargo items")
    return
  w.set_forced_input(0.0, 1.0)
  w.stress_mode = true
  for i in 60:
    await physics_frame
  if w.scooter.global_position.z >= -0.2:
    _fail("Scooter did not accelerate forward: z=" + str(w.scooter.global_position.z))
    return
  w.reset_run()
  await physics_frame
  if absf(w.scooter.global_position.z) > 0.2:
    _fail("Reset failed")
    return
  w.queue_free()
  print("SMOKE_TEST_PASS")
  quit(0)
