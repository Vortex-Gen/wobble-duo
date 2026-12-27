extends SceneTree

func _fail(msg: String) -> void:
  push_error(msg)
  printerr("FAIL: " + msg)
  quit(1)

func _initialize() -> void:
  var fa := FileAccess.open("res://assets/manifest.json", FileAccess.READ)
  if fa == null:
    _fail("Missing manifest.json")
    return
  var man: Variant = JSON.parse_string(fa.get_as_text())
  if typeof(man) != TYPE_DICTIONARY:
    _fail("Invalid manifest.json")
    return
  for rel in (man as Dictionary).get("required_outputs", []):
    var p: String = "res://" + str(rel)
    if p.ends_with(".json"):
      if not FileAccess.file_exists(p):
        _fail("Missing json: " + p)
        return
    elif not ResourceLoader.exists(p) or load(p) == null:
      _fail("Unloadable asset: " + p)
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
    _fail("Scooter did not accelerate: z=" + str(w.scooter.global_position.z))
    return
  w.reset_run()
  await physics_frame
  if absf(w.scooter.global_position.z) > 0.2:
    _fail("Reset failed")
    return
  w.queue_free()
  print("SMOKE_TEST_PASS")
  quit(0)
