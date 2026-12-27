extends Node3D

var target: Node3D
var _arm: SpringArm3D
var _cam: Camera3D

func _ready() -> void:
  _arm = SpringArm3D.new()
  var sp := SphereShape3D.new()
  sp.radius = 0.25
  _arm.shape = sp
  _arm.spring_length = 3.35
  _arm.margin = 0.2
  _arm.collision_mask = 1
  _arm.position = Vector3(0.0, 1.38, 0.0)
  _arm.rotation.x = -0.15
  add_child(_arm)
  _cam = Camera3D.new()
  _cam.fov = 58.0
  _cam.current = true
  _arm.add_child(_cam)

func _physics_process(delta: float) -> void:
  if target == null:
    return
  var t: float = 1.0 - exp(-10.0 * delta)
  global_position = global_position.lerp(target.global_position, t)
  rotation.y = lerp_angle(rotation.y, target.global_rotation.y, 1.0 - exp(-7.5 * delta))
  var spd: float = 0.0
  if target is RigidBody3D:
    spd = (target as RigidBody3D).linear_velocity.length()
  _cam.fov = lerpf(_cam.fov, 58.0 + clampf(spd / 17.5, 0.0, 1.0) * 8.0, 4.0 * delta)
  if _cam.global_position.y < 0.65:
    _cam.global_position.y = 0.65

func snap_to_target() -> void:
  if target == null:
    return
  global_position = target.global_position
  rotation.y = target.global_rotation.y

func get_camera() -> Camera3D:
  return _cam
