extends RigidBody3D

@export var max_speed: float = 21.0
var throttle_input: float = 0.0
var brake_input: float = 0.0
var steer_input: float = 0.0
var speed_kmh: float = 0.0
var _ray_front: RayCast3D
var _ray_rear: RayCast3D
var _wheel_front: Node3D
var _wheel_rear: Node3D
var _steer_pivot: Node3D

func _ready() -> void:
  mass = 95.0
  continuous_cd = true
  can_sleep = false
  collision_layer = 2
  collision_mask = 1 | 4
  center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
  center_of_mass = Vector3(0.0, -0.15, 0.0)
  var mat := PhysicsMaterial.new()
  mat.friction = 0.35
  mat.bounce = 0.05
  physics_material_override = mat
  _build_scooter()

func _add_part(p: Node3D, sz: Vector3, pos: Vector3, col: Color, make_col: bool) -> void:
  var mi := MeshInstance3D.new()
  var bm := BoxMesh.new()
  bm.size = sz
  var sm := StandardMaterial3D.new()
  sm.albedo_color = col
  sm.roughness = 0.55
  bm.material = sm
  mi.mesh = bm
  mi.position = pos
  p.add_child(mi)
  if make_col:
    var cs := CollisionShape3D.new()
    var bs := BoxShape3D.new()
    bs.size = sz
    cs.shape = bs
    cs.position = pos
    p.add_child(cs)

func _make_wheel(pos: Vector3) -> Node3D:
  var pivot := Node3D.new()
  pivot.position = pos
  add_child(pivot)
  var mi := MeshInstance3D.new()
  var cm := CylinderMesh.new()
  cm.top_radius = 0.24
  cm.bottom_radius = 0.24
  cm.height = 0.16
  var sm := StandardMaterial3D.new()
  sm.albedo_color = Color(0.12, 0.13, 0.16)
  sm.roughness = 0.85
  cm.material = sm
  mi.mesh = cm
  mi.rotation.z = PI * 0.5
  pivot.add_child(mi)
  return pivot

func _build_scooter() -> void:
  var bc := Color(0.16, 0.62, 0.86)
  var dc := Color(0.15, 0.18, 0.22)
  var rc := Color(0.88, 0.52, 0.14)
  _add_part(self, Vector3(0.56, 0.16, 1.38), Vector3(0.0, 0.24, -0.02), bc, true)
  _add_part(self, Vector3(0.46, 0.62, 0.24), Vector3(0.0, 0.62, -0.58), bc, true)
  _add_part(self, Vector3(0.40, 0.18, 0.58), Vector3(0.0, 0.41, -0.08), dc, true)
  _add_part(self, Vector3(0.96, 0.08, 0.96), Vector3(0.0, 0.46, 0.58), rc, true)
  _add_part(self, Vector3(0.06, 0.07, 0.96), Vector3(-0.45, 0.535, 0.58), rc, true)
  _add_part(self, Vector3(0.06, 0.07, 0.96), Vector3(0.45, 0.535, 0.58), rc, true)
  _add_part(self, Vector3(0.96, 0.07, 0.06), Vector3(0.0, 0.535, 1.03), rc, true)
  _add_part(self, Vector3(0.96, 0.07, 0.06), Vector3(0.0, 0.535, 0.13), rc, true)
  _steer_pivot = Node3D.new()
  _steer_pivot.position = Vector3(0.0, 0.96, -0.60)
  add_child(_steer_pivot)
  _add_part(_steer_pivot, Vector3(0.76, 0.06, 0.06), Vector3.ZERO, dc, false)
  _wheel_front = _make_wheel(Vector3(0.0, 0.02, -0.70))
  _wheel_rear = _make_wheel(Vector3(0.0, 0.02, 0.66))
  _ray_front = _make_ray(Vector3(0.0, 0.28, -0.70))
  _ray_rear = _make_ray(Vector3(0.0, 0.28, 0.66))

func _make_ray(pos: Vector3) -> RayCast3D:
  var r := RayCast3D.new()
  r.position = pos
  r.target_position = Vector3(0.0, -0.62, 0.0)
  r.collision_mask = 1
  r.enabled = true
  add_child(r)
  return r

func _physics_process(delta: float) -> void:
  var fwd: Vector3 = -global_transform.basis.z
  var right: Vector3 = global_transform.basis.x
  var up: Vector3 = global_transform.basis.y
  var fwd_speed: float = linear_velocity.dot(fwd)
  speed_kmh = absf(fwd_speed) * 3.6
  var grounded := 0
  for i in 2:
    var ray: RayCast3D = _ray_front if i == 0 else _ray_rear
    var whl: Node3D = _wheel_front if i == 0 else _wheel_rear
    ray.force_raycast_update()
    if ray.is_colliding():
      grounded += 1
      var dist: float = ray.global_position.distance_to(ray.get_collision_point())
      var comp: float = clampf(0.62 - dist, 0.0, 0.55)
      var pt_vel: Vector3 = linear_velocity + angular_velocity.cross(ray.global_position - global_position)
      var f_mag: float = clampf(comp * 4200.0 - pt_vel.dot(up) * 340.0, 0.0, 2600.0)
      apply_force(up * f_mag, ray.global_position - global_position)
      whl.position.y = 0.28 - dist + 0.24
    else:
      whl.position.y = -0.10
    whl.rotate_x(-fwd_speed * delta / 0.24)
  _steer_pivot.rotation.y = lerpf(_steer_pivot.rotation.y, steer_input * 0.35, 12.0 * delta)
  if grounded > 0:
    if throttle_input > 0.01:
      var ratio: float = clampf(fwd_speed / max_speed, 0.0, 1.0)
      apply_central_force(fwd * 1550.0 * throttle_input * (1.0 - ratio * 0.85))
    elif brake_input > 0.01:
      if fwd_speed > 0.6:
        apply_central_force(-fwd * 1750.0 * brake_input)
      elif fwd_speed > -5.5:
        apply_central_force(-fwd * 650.0 * brake_input)
    else:
      apply_central_force(-fwd * fwd_speed * 28.0)
    var lat_vel: float = linear_velocity.dot(right)
    apply_central_force(-right * clampf(lat_vel * 880.0, -2400.0, 2400.0))
    var s_fac: float = clampf(absf(fwd_speed) / 4.5, 0.2, 1.0)
    var d_sgn: float = -1.0 if fwd_speed < -0.5 else 1.0
    var yaw_v: float = angular_velocity.dot(Vector3.UP)
    apply_torque(Vector3.UP * (steer_input * d_sgn * 270.0 * s_fac - yaw_v * 145.0))
  var lean: float = -steer_input * 0.16 * clampf(absf(fwd_speed) / 12.0, 0.0, 1.0)
  var t_up: Vector3 = (Vector3.UP + right * lean).normalized()
  var corr: Vector3 = up.cross(t_up)
  apply_torque(corr * 640.0 - fwd * angular_velocity.dot(fwd) * 135.0 - right * angular_velocity.dot(right) * 55.0)

func reset_scooter(pos: Vector3, init_vel: Vector3 = Vector3.ZERO) -> void:
  global_transform = Transform3D(Basis.IDENTITY, pos)
  linear_velocity = init_vel
  angular_velocity = Vector3.ZERO
  throttle_input = 0.0
  brake_input = 0.0
  steer_input = 0.0
