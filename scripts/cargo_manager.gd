extends Node3D

var items: Array[RigidBody3D] = []
var _offs: Array[Vector3] = []

func spawn_all(s_pos: Vector3) -> void:
  for b in items:
    if is_instance_valid(b):
      b.queue_free()
  items.clear()
  _offs.clear()
  _box("DeliveryBox", Vector3(-0.21, 0.65, 0.44), Vector3(0.40, 0.28, 0.42), 2.2, 0.80, 0.06, Color(0.76, 0.56, 0.34), s_pos)
  _box("Suitcase", Vector3(0.21, 0.64, 0.44), Vector3(0.38, 0.26, 0.42), 3.8, 0.78, 0.08, Color(0.14, 0.58, 0.56), s_pos)
  _cap("GasCylinder", Vector3(-0.20, 0.71, 0.82), 0.14, 0.40, 6.0, 0.75, 0.08, Color(0.84, 0.22, 0.18), s_pos)
  _box("WaterCan", Vector3(0.20, 0.67, 0.82), Vector3(0.30, 0.32, 0.30), 4.6, 0.80, 0.05, Color(0.20, 0.56, 0.94), s_pos)
  _box("PartyCake", Vector3(0.0, 0.90, 0.44), Vector3(0.34, 0.20, 0.34), 1.3, 0.75, 0.12, Color(0.95, 0.52, 0.72), s_pos)

func _body(id: String, off: Vector3, m: float, fr: float, bn: float, sp: Vector3) -> RigidBody3D:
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
  add_child(rb)
  items.append(rb)
  _offs.append(off)
  return rb

func _box(id: String, off: Vector3, sz: Vector3, m: float, fr: float, bn: float, c: Color, sp: Vector3) -> void:
  var rb := _body(id, off, m, fr, bn, sp)
  var mi := MeshInstance3D.new()
  var bm := BoxMesh.new()
  bm.size = sz
  var sm := StandardMaterial3D.new()
  sm.albedo_color = c
  sm.roughness = 0.5
  bm.material = sm
  mi.mesh = bm
  rb.add_child(mi)
  var cs := CollisionShape3D.new()
  var bs := BoxShape3D.new()
  bs.size = sz
  cs.shape = bs
  rb.add_child(cs)

func _cap(id: String, off: Vector3, r: float, h: float, m: float, fr: float, bn: float, c: Color, sp: Vector3) -> void:
  var rb := _body(id, off, m, fr, bn, sp)
  var mi := MeshInstance3D.new()
  var cm := CapsuleMesh.new()
  cm.radius = r
  cm.height = h
  var sm := StandardMaterial3D.new()
  sm.albedo_color = c
  sm.roughness = 0.45
  cm.material = sm
  mi.mesh = cm
  rb.add_child(mi)
  var cs := CollisionShape3D.new()
  var cp := CapsuleShape3D.new()
  cp.radius = r
  cp.height = h
  cs.shape = cp
  rb.add_child(cs)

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
