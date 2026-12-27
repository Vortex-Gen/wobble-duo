extends Node3D

var items: Array[RigidBody3D] = []
var _offs: Array[Vector3] = []

func spawn_all(s_pos: Vector3) -> void:
  for b in items:
    if is_instance_valid(b):
      b.queue_free()
  items.clear()
  _offs.clear()
  _add("DeliveryBox", "res://assets/ready/models/cargo_box.glb", Vector3(-0.18, 0.72, 0.44), Vector3(0.30, 0.30, 0.30), 2.4, 0.82, 0.04, false, s_pos)
  _add("MiniFridge", "res://assets/ready/models/cargo_fridge.glb", Vector3(0.18, 0.85, 0.46), Vector3(0.30, 0.54, 0.30), 6.2, 0.80, 0.04, false, s_pos)
  _add("GasCylinder", "res://assets/ready/models/cargo_cylinder.glb", Vector3(-0.18, 0.82, 0.78), Vector3(0.30, 0.50, 0.30), 14.2, 0.78, 0.05, true, s_pos)
  _add("WaterCan", "res://assets/ready/models/cargo_watercan.glb", Vector3(0.18, 0.77, 0.78), Vector3(0.28, 0.38, 0.28), 16.0, 0.80, 0.03, true, s_pos)
  _add("PartyCake", "res://assets/ready/models/cargo_cake.glb", Vector3(-0.18, 0.99, 0.44), Vector3(0.28, 0.20, 0.28), 1.8, 0.76, 0.06, true, s_pos)

func _add(id: String, path: String, off: Vector3, sz: Vector3, m: float, fr: float, bn: float, cyl: bool, sp: Vector3) -> void:
  var rb := RigidBody3D.new()
  rb.name = id
  rb.mass = m
  rb.continuous_cd = true
  rb.can_sleep = false
  rb.collision_layer = 4
  rb.collision_mask = 1 | 2 | 4
  var pm := PhysicsMaterial.new()
  pm.friction = fr
  pm.bounce = bn
  rb.physics_material_override = pm
  rb.position = sp + off
  var res: PackedScene = load(path)
  if res == null:
    push_error("Missing cargo model: " + path)
  else:
    var vis: Node3D = res.instantiate()
    vis.position = Vector3(0.0, -sz.y * 0.5, 0.0)
    rb.add_child(vis)
  var cs := CollisionShape3D.new()
  if cyl:
    var cp := CylinderShape3D.new()
    cp.radius = sz.x * 0.5
    cp.height = sz.y
    cs.shape = cp
  else:
    var bs := BoxShape3D.new()
    bs.size = sz
    cs.shape = bs
  rb.add_child(cs)
  add_child(rb)
  items.append(rb)
  _offs.append(off)

func reset_cargo(s_pos: Vector3, vel: Vector3 = Vector3.ZERO) -> void:
  for i in items.size():
    var rb := items[i]
    rb.global_transform = Transform3D(Basis.IDENTITY, s_pos + _offs[i])
    rb.linear_velocity = vel
    rb.angular_velocity = Vector3.ZERO

func count_on_rack(s_pos: Vector3) -> int:
  var cnt := 0
  for rb in items:
    if rb.global_position.y > 0.35 and rb.global_position.distance_to(s_pos) < 2.2:
      cnt += 1
  return cnt

func clamp_out_of_bounds() -> void:
  for rb in items:
    if not rb.global_position.is_finite() or rb.global_position.y < -1.0:
      rb.global_position = Vector3(0.0, 1.0, -5.0)
      rb.linear_velocity = Vector3.ZERO
      rb.angular_velocity = Vector3.ZERO
