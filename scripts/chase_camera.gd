extends Node3D

var target: Node3D
var cam_mode: int = 0
var shake_enabled: bool = true
var _arm: SpringArm3D
var _cam: Camera3D
var _shake: float = 0.0

func _ready() -> void:
  _arm = SpringArm3D.new()
  var sp := SphereShape3D.new()
  sp.radius = 0.22
  _arm.shape = sp
  _arm.margin = 0.2
  _arm.collision_mask = 1
  add_child(_arm)
  _cam = Camera3D.new()
  _cam.current = true
  _arm.add_child(_cam)
  _apply_mode()

func _apply_mode() -> void:
  if cam_mode == 0:
    _arm.position = Vector3(0.20, 1.38, 0.0)
    _arm.spring_length = 3.25
    _arm.rotation = Vector3(-0.14, 0.0, 0.0)
  elif cam_mode == 1:
    _arm.position = Vector3(0.0, 1.24, -0.32)
    _arm.spring_length = 0.05
    _arm.rotation = Vector3(-0.10, 0.0, 0.0)
  else:
    _arm.position = Vector3(0.0, 1.15, 0.15)
    _arm.spring_length = 3.60
    _arm.rotation = Vector3(-0.10, -1.10, 0.0)

func cycle_mode() -> String:
  cam_mode = (cam_mode + 1) % 3
  _apply_mode()
  return ["CHASE", "POV", "SIDE"][cam_mode]

func add_shake(amt: float) -> void:
  if shake_enabled: _shake = minf(1.0, _shake + amt)

func _physics_process(delta: float) -> void:
  if target == null: return
  var t: float = 1.0 - exp(-12.0 * delta)
  global_position = global_position.lerp(target.global_position, t)
  rotation.y = lerp_angle(rotation.y, target.global_rotation.y, 1.0 - exp(-8.5 * delta))
  var spd: float = (target as RigidBody3D).linear_velocity.length() if target is RigidBody3D else 0.0
  var base_fov: float = 72.0 if cam_mode == 1 else 58.0
  _cam.fov = lerpf(_cam.fov, base_fov + clampf(spd / 17.5, 0.0, 1.0) * 8.0, 4.0 * delta)
  _shake = maxf(0.0, _shake - delta * 2.8)
  _cam.h_offset = randf_range(-0.08, 0.08) * _shake
  _cam.v_offset = randf_range(-0.08, 0.08) * _shake
  if _cam.global_position.y < 0.65: _cam.global_position.y = 0.65

func snap_to_target() -> void:
  if target == null: return
  global_position = target.global_position
  rotation.y = target.global_rotation.y
  _shake = 0.0

func get_camera() -> Camera3D: return _cam
