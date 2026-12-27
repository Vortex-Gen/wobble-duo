extends SceneTree

func _fail(msg: String) -> void:
  push_error(msg)
  printerr("STRESS_FAIL: " + msg)
  quit(1)

func _initialize() -> void:
  var packed: PackedScene = load("res://scenes/stage1_main.tscn")
  var w := packed.instantiate()
  w.stress_mode = true
  root.add_child(w)
  await process_frame
  var rng := RandomNumberGenerator.new()
  rng.seed = 48001
  var cam: Camera3D = w.cam_rig.get_camera()
  for run in 1000:
    var sx: float = rng.randf_range(-5.5, 5.5)
    var sz: float = rng.randf_range(-205.0, -5.0)
    var spd: float = rng.randf_range(14.0, 21.0)
    w.reset_run_at(Vector3(sx, 0.20, sz), Vector3(0.0, 0.0, -spd))
    w.set_forced_input(rng.randf_range(-1.0, 1.0), 1.0)
    for t in 30:
      await physics_frame
      var sp: Vector3 = w.scooter.global_position
      if not sp.is_finite() or not w.scooter.linear_velocity.is_finite():
        _fail("NaN scooter at run %d" % run)
        return
      if sp.y < -0.35 or absf(sp.x) > 10.9 or sp.z > 15.8 or sp.z < -243.8:
        _fail("Scooter clip at run %d pos=%s" % [run, str(sp)])
        return
      for rb in w.cargo.items:
        var cp: Vector3 = rb.global_position
        if not cp.is_finite() or cp.y < -0.35 or absf(cp.x) > 10.9:
          _fail("Cargo clip %s at run %d pos=%s" % [rb.name, run, str(cp)])
          return
      if not cam.global_position.is_finite() or cam.global_position.y < 0.5:
        _fail("Camera clip at run %d" % run)
        return
    if w.scooter.linear_velocity.length() < 0.5:
      _fail("Scooter stuck at run %d" % run)
      return
    if (run + 1) % 250 == 0:
      print("STRESS_PROGRESS %d/1000" % (run + 1))
  w.queue_free()
  print("STRESS_TEST_PASS 1000/1000")
  quit(0)
