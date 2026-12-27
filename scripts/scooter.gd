extends RigidBody3D

signal big_bump(intensity: float)
@export var max_speed: float = 17.5
var throttle_input: float = 0.0
var brake_input: float = 0.0
var steer_input: float = 0.0
var speed_kmh: float = 0.0
var rack_y: float = 0.74
var _ray_f: RayCast3D
var _ray_r: RayCast3D
var _driver_vis: Node3D
var _partner_vis: Node3D
var _tail_mat: StandardMaterial3D
var _prev_load := [0.0, 0.0]

func _ready() -> void:
  mass = 235.0
  continuous_cd = true
  can_sleep = false
  collision_layer = 2
  collision_mask = 1 | 4
  center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
  center_of_mass = Vector3(0.0, 0.24, 0.06)
  var pm := PhysicsMaterial.new()
  pm.friction = 0.30
  pm.bounce = 0.04
  physics_material_override = pm
  var anc := _load_anchors()
  rack_y = float(anc.get("rack_y", 0.74))
  _build_colliders()
  _build_visuals(anc)
  _ray_f = _make_ray(Vector3(0.0, 0.30, -0.68))
  _ray_r = _make_ray(Vector3(0.0, 0.30, 0.62))

func _load_anchors() -> Dictionary:
  var fb := {"driver_y": 0.72, "partner_y": 0.76, "rack_y": 0.74}
  var fa := FileAccess.open("res://assets/ready/scooter_anchors.json", FileAccess.READ)
  if fa == null: return fb
  var d: Variant = JSON.parse_string(fa.get_as_text())
  return d if typeof(d) == TYPE_DICTIONARY else fb

func _add_col(sz: Vector3, pos: Vector3) -> void:
  var cs := CollisionShape3D.new()
  var bs := BoxShape3D.new()
  bs.size = sz
  cs.shape = bs
  cs.position = pos
  add_child(cs)

func _build_colliders() -> void:
  _add_col(Vector3(0.50, 0.24, 1.44), Vector3(0.0, 0.26, 0.0))
  _add_col(Vector3(0.44, 0.56, 0.24), Vector3(0.0, 0.64, -0.52))
  _add_col(Vector3(0.64, 0.04, 0.60), Vector3(0.0, rack_y - 0.02, 0.66))
  _add_col(Vector3(0.04, 0.04, 0.60), Vector3(-0.30, rack_y + 0.01, 0.66))
  _add_col(Vector3(0.04, 0.04, 0.60), Vector3(0.30, rack_y + 0.01, 0.66))
  _add_col(Vector3(0.64, 0.04, 0.04), Vector3(0.0, rack_y + 0.01, 0.94))

func _spawn_glb(path: String, pos: Vector3) -> Node3D:
  var res: PackedScene = load(path)
  if res == null:
    push_error("Missing model: " + path)
    return Node3D.new()
  var n: Node3D = res.instantiate()
  n.position = pos
  add_child(n)
  return n

func _build_visuals(anc: Dictionary) -> void:
  _spawn_glb("res://assets/ready/models/scooter.glb", Vector3.ZERO)
  var dy: float = float(anc.get("driver_y", 0.72)) - 0.04
  var py: float = float(anc.get("partner_y", 0.76)) - 0.04
  _driver_vis = _spawn_glb("res://assets/ready/models/driver.glb", Vector3(0.0, dy, -0.10))
  _partner_vis = _spawn_glb("res://assets/ready/models/partner.glb", Vector3(0.0, py, 0.20))
  var hl := SpotLight3D.new()
  hl.position = Vector3(0.0, 0.92, -0.68)
  hl.rotation_degrees = Vector3(-10.0, 0.0, 0.0)
  hl.light_color = Color(1.0, 0.94, 0.80)
  hl.light_energy = 2.0
  hl.spot_range = 22.0
  hl.spot_angle = 35.0
  add_child(hl)
  var tl := MeshInstance3D.new()
  var bm := BoxMesh.new()
  bm.size = Vector3(0.16, 0.05, 0.04)
  _tail_mat = StandardMaterial3D.new()
  _tail_mat.albedo_color = Color(0.85, 0.08, 0.06)
  _tail_mat.emission_enabled = true
  _tail_mat.emission = Color(1.0, 0.12, 0.08)
  _tail_mat.emission_energy_multiplier = 0.8
  bm.material = _tail_mat
  tl.mesh = bm
  tl.position = Vector3(0.0, 0.56, 0.92)
  add_child(tl)

func _make_ray(pos: Vector3) -> RayCast3D:
  var r := RayCast3D.new()
  r.position = pos
  r.target_position = Vector3(0.0, -0.54, 0.0)
  r.collision_mask = 1
  r.enabled = true
  add_child(r)
  return r

func _physics_process(delta: float) -> void:
  var fwd: Vector3 = -global_transform.basis.z
  var right: Vector3 = global_transform.basis.x
  var up: Vector3 = global_transform.basis.y
  var fwd_v: float = linear_velocity.dot(fwd)
  speed_kmh = absf(fwd_v) * 3.6
  var loads := [0.0, 0.0]
  for i in 2:
    var ray: RayCast3D = _ray_f if i == 0 else _ray_r
    ray.force_raycast_update()
    if ray.is_colliding():
      var d: float = ray.global_position.distance_to(ray.get_collision_point())
      var comp: float = clampf(0.54 - d, 0.0, 0.44)
      var rel: Vector3 = ray.global_position - global_position
      var pv: Vector3 = linear_velocity + angular_velocity.cross(rel)
      var k: float = 9200.0 if i == 0 else 10800.0
      var c: float = 480.0 if i == 0 else 540.0
      var fn: float = clampf(comp * k - pv.dot(up) * c, 0.0, 5200.0)
      if fn - _prev_load[i] > 1100.0 and fwd_v > 8.5:
        fn += 620.0
        big_bump.emit(clampf((fn - _prev_load[i]) / 2400.0, 0.3, 1.0))
      apply_force(up * fn, rel)
      loads[i] = fn
    _prev_load[i] = loads[i]
  var rear_patch := Vector3(0.0, -0.10, 0.62)
  var front_patch := Vector3(0.0, -0.10, -0.68)
  if loads[1] > 10.0 and throttle_input > 0.01 and fwd_v < max_speed:
    var ratio: float = clampf(fwd_v / max_speed, 0.0, 1.0)
    var drv: float = minf(1950.0 * throttle_input * (1.0 - ratio * 0.72), loads[1] * 1.15)
    apply_force(fwd * drv, global_transform.basis * rear_patch)
  if (loads[0] + loads[1]) > 10.0:
    if brake_input > 0.01:
      var bf: float = minf(2850.0 * brake_input, (loads[0] + loads[1]) * 0.95)
      if fwd_v > 0.4:
        apply_force(-fwd * bf * 0.65, global_transform.basis * front_patch)
        apply_force(-fwd * bf * 0.35, global_transform.basis * rear_patch)
      elif fwd_v > -5.0:
        apply_central_force(-fwd * 720.0 * brake_input)
    elif throttle_input <= 0.01:
      apply_central_force(-fwd * fwd_v * 34.0)
    var lat_v: float = linear_velocity.dot(right)
    var max_lat: float = (loads[0] + loads[1]) * 0.92
    var lat_f: float = clampf(lat_v * 1400.0, -max_lat, max_lat)
    apply_central_force(-right * lat_f)
    var s_fac: float = clampf(absf(fwd_v) / 4.0, 0.25, 1.0)
    var d_sgn: float = -1.0 if fwd_v < -0.5 else 1.0
    var yaw_v: float = angular_velocity.dot(Vector3.UP)
    apply_torque(Vector3.UP * (steer_input * d_sgn * 540.0 * s_fac - yaw_v * 290.0))
  var yaw_r: float = angular_velocity.dot(Vector3.UP)
  var lean: float = clampf(-atan(fwd_v * yaw_r / 9.81), -0.42, 0.42)
  var t_up: Vector3 = (Vector3.UP + right * lean).normalized()
  var corr: Vector3 = up.cross(t_up)
  apply_torque(corr * 1350.0 - fwd * angular_velocity.dot(fwd) * 260.0 - right * angular_velocity.dot(right) * 140.0)
  _tail_mat.emission_energy_multiplier = 4.2 if brake_input > 0.05 else 0.8
  _driver_vis.rotation.z = lerpf(_driver_vis.rotation.z, steer_input * 0.14, 8.0 * delta)
  _partner_vis.rotation.z = lerpf(_partner_vis.rotation.z, steer_input * 0.10, 6.0 * delta)

func reset_scooter(pos: Vector3, init_vel: Vector3 = Vector3.ZERO) -> void:
  global_transform = Transform3D(Basis.IDENTITY, pos)
  linear_velocity = init_vel
  angular_velocity = Vector3.ZERO
  throttle_input = 0.0
  brake_input = 0.0
  steer_input = 0.0
