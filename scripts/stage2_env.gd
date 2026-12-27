extends Node3D

func build_lane(goal_z: float) -> void:
  _setup_sky_light()
  _build_road_and_walls(goal_z)
  _build_colony_props()

func _pbr_mat(prefix: String, uv: Vector3) -> StandardMaterial3D:
  var sm := StandardMaterial3D.new()
  sm.albedo_texture = load("res://assets/ready/tex/%s_diff.jpg" % prefix)
  sm.normal_enabled = true
  sm.normal_texture = load("res://assets/ready/tex/%s_nor.jpg" % prefix)
  var arm: Texture2D = load("res://assets/ready/tex/%s_arm.jpg" % prefix)
  sm.roughness = 1.0
  sm.roughness_texture = arm
  sm.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
  sm.ao_enabled = true
  sm.ao_texture = arm
  sm.ao_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
  sm.uv1_scale = uv
  return sm

func _setup_sky_light() -> void:
  var we := WorldEnvironment.new()
  var env := Environment.new()
  env.background_mode = Environment.BG_SKY
  var sky := Sky.new()
  var pmat := PanoramaSkyMaterial.new()
  pmat.panorama = load("res://assets/ready/sky/daylight_1k.hdr")
  sky.sky_material = pmat
  env.sky = sky
  env.tonemap_mode = Environment.TONE_MAPPER_ACES
  env.tonemap_exposure = 1.05
  env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
  env.ambient_light_sky_contribution = 0.85
  env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
  env.fog_enabled = true
  env.fog_mode = Environment.FOG_MODE_EXPONENTIAL
  env.fog_light_color = Color(0.78, 0.84, 0.90)
  env.fog_density = 0.0022
  we.environment = env
  add_child(we)
  var sun := DirectionalLight3D.new()
  sun.rotation_degrees = Vector3(-42.0, 28.0, 0.0)
  sun.light_color = Color(1.0, 0.95, 0.88)
  sun.light_energy = 1.35
  sun.shadow_enabled = true
  sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
  sun.directional_shadow_max_distance = 75.0
  add_child(sun)

func _add_box(pos: Vector3, sz: Vector3, mat: Material, col: bool) -> void:
  var sb := StaticBody3D.new()
  sb.collision_layer = 1
  sb.position = pos
  var mi := MeshInstance3D.new()
  var bm := BoxMesh.new()
  bm.size = sz
  bm.material = mat
  mi.mesh = bm
  sb.add_child(mi)
  if col:
    var cs := CollisionShape3D.new()
    var bs := BoxShape3D.new()
    bs.size = sz
    cs.shape = bs
    sb.add_child(cs)
  add_child(sb)

func _add_bump(x: float, z: float, w: float) -> void:
  var sb := StaticBody3D.new()
  sb.collision_layer = 1
  sb.position = Vector3(x, -0.05, z)
  sb.rotation.z = PI * 0.5
  var mi := MeshInstance3D.new()
  var cm := CapsuleMesh.new()
  cm.radius = 0.16
  cm.height = w
  var sm := StandardMaterial3D.new()
  sm.albedo_color = Color(0.92, 0.65, 0.10)
  sm.roughness = 0.65
  cm.material = sm
  mi.mesh = cm
  sb.add_child(mi)
  var cs := CollisionShape3D.new()
  var cp := CapsuleShape3D.new()
  cp.radius = 0.16
  cp.height = w
  cs.shape = cp
  sb.add_child(cs)
  add_child(sb)

func _build_road_and_walls(goal_z: float) -> void:
  var rmat := _pbr_mat("asphalt", Vector3(6.0, 72.0, 1.0))
  var pmat := _pbr_mat("pavement", Vector3(2.0, 72.0, 1.0))
  var wmat := StandardMaterial3D.new()
  wmat.albedo_color = Color(0.76, 0.72, 0.64)
  var gmat := StandardMaterial3D.new()
  gmat.albedo_color = Color(0.16, 0.68, 0.34)
  _add_box(Vector3(0.0, -1.0, -114.0), Vector3(22.0, 2.0, 280.0), rmat, true)
  _add_box(Vector3(-10.75, 0.9, -114.0), Vector3(1.5, 1.8, 280.0), wmat, true)
  _add_box(Vector3(10.75, 0.9, -114.0), Vector3(1.5, 1.8, 280.0), wmat, true)
  _add_box(Vector3(-14.5, -0.4, -114.0), Vector3(7.0, 1.0, 280.0), pmat, false)
  _add_box(Vector3(14.5, -0.4, -114.0), Vector3(7.0, 1.0, 280.0), pmat, false)
  _add_box(Vector3(0.0, 1.25, 16.0), Vector3(22.0, 2.5, 2.0), wmat, true)
  _add_box(Vector3(0.0, 1.25, -244.0), Vector3(22.0, 2.5, 2.0), wmat, true)
  for z in [-22.0, -74.0, -126.0, -178.0]:
    _add_bump(0.0, z, 19.6)
  for z in [-48.0, -152.0]:
    _add_bump(-4.8, z, 9.5)
  for z in [-100.0, -200.0]:
    _add_bump(4.8, z, 9.5)
  _add_box(Vector3(-6.5, 2.5, goal_z), Vector3(1.0, 5.0, 1.0), gmat, true)
  _add_box(Vector3(6.5, 2.5, goal_z), Vector3(1.0, 5.0, 1.0), gmat, true)
  _add_box(Vector3(0.0, 5.0, goal_z), Vector3(14.0, 1.0, 1.0), gmat, true)

func _spawn_prop(path: String, pos: Vector3, yaw: float) -> void:
  var res: PackedScene = load(path)
  if res == null:
    push_error("Missing prop: " + path)
    return
  var n: Node3D = res.instantiate()
  n.position = pos
  n.rotation.y = yaw
  add_child(n)

func _build_colony_props() -> void:
  for i in 12:
    var z: float = -8.0 - i * 19.0
    _spawn_prop("res://assets/ready/models/house_%d.glb" % (i % 4), Vector3(-16.0, 0.1, z), PI * 0.5)
    _spawn_prop("res://assets/ready/models/house_%d.glb" % ((i + 2) % 4), Vector3(16.0, 0.1, z), -PI * 0.5)
    _spawn_prop("res://assets/ready/models/tree_%d.glb" % (i % 2), Vector3(-12.4, 0.1, z - 8.5), float(i))
    _spawn_prop("res://assets/ready/models/tree_%d.glb" % ((i + 1) % 2), Vector3(12.4, 0.1, z - 8.5), float(i))
    _spawn_prop("res://assets/ready/models/bush_0.glb", Vector3(-12.0 if i % 2 == 0 else 12.0, 0.1, z + 4.0), 0.0)
