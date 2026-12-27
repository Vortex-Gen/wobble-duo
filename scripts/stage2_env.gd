extends Node3D

func build_lane(goal_z: float) -> void:
  _setup_sky_light()
  _build_road_and_walls(goal_z)
  _build_colony_props()

func _pbr_mat(prefix: String, uv: Vector3, tint: Color) -> StandardMaterial3D:
  var sm := StandardMaterial3D.new()
  sm.albedo_color = tint
  sm.albedo_texture = load("res://assets/ready/tex/%s_diff.jpg" % prefix)
  sm.normal_enabled = true
  sm.normal_scale = 0.42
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
  var ps := ProceduralSkyMaterial.new()
  ps.sky_top_color = Color(0.14, 0.42, 0.86)
  ps.sky_horizon_color = Color(0.58, 0.78, 0.96)
  ps.ground_bottom_color = Color(0.20, 0.22, 0.20)
  ps.ground_horizon_color = Color(0.52, 0.56, 0.60)
  sky.sky_material = ps
  env.sky = sky
  env.tonemap_mode = Environment.TONE_MAPPER_ACES
  env.tonemap_exposure = 0.78
  env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
  env.ambient_light_energy = 0.26
  env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
  env.fog_enabled = true
  env.fog_mode = Environment.FOG_MODE_EXPONENTIAL
  env.fog_light_color = Color(0.75, 0.80, 0.86)
  env.fog_density = 0.0014
  we.environment = env
  add_child(we)
  var sun := DirectionalLight3D.new()
  sun.rotation_degrees = Vector3(-38.0, 32.0, 0.0)
  sun.light_color = Color(1.0, 0.93, 0.82)
  sun.light_energy = 1.35
  sun.shadow_enabled = true
  sun.shadow_bias = 0.035
  sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
  sun.directional_shadow_max_distance = 55.0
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
  sb.position = Vector3(x, -0.01, z)
  sb.rotation.z = PI * 0.5
  var mi := MeshInstance3D.new()
  var cm := CapsuleMesh.new()
  cm.radius = 0.17
  cm.height = w
  var sm := StandardMaterial3D.new()
  sm.albedo_color = Color(0.95, 0.72, 0.12)
  sm.roughness = 0.6
  cm.material = sm
  mi.mesh = cm
  sb.add_child(mi)
  var cs := CollisionShape3D.new()
  var cp := CapsuleShape3D.new()
  cp.radius = 0.17
  cp.height = w
  cs.shape = cp
  sb.add_child(cs)
  add_child(sb)

func _build_road_and_walls(goal_z: float) -> void:
  var rmat := _pbr_mat("asphalt", Vector3(5.0, 130.0, 1.0), Color(0.68, 0.70, 0.72))
  var pmat := _pbr_mat("pavement", Vector3(2.0, 95.0, 1.0), Color(0.68, 0.66, 0.62))
  var wmat := StandardMaterial3D.new()
  wmat.albedo_color = Color(0.68, 0.60, 0.50)
  var ymat := StandardMaterial3D.new()
  ymat.albedo_color = Color(0.94, 0.76, 0.18)
  var gmat := StandardMaterial3D.new()
  gmat.albedo_color = Color(0.16, 0.64, 0.32)
  _add_box(Vector3(0.0, -1.0, -114.0), Vector3(11.0, 2.0, 280.0), rmat, true)
  _add_box(Vector3(-6.25, 0.75, -114.0), Vector3(1.5, 1.5, 280.0), wmat, true)
  _add_box(Vector3(6.25, 0.75, -114.0), Vector3(1.5, 1.5, 280.0), wmat, true)
  _add_box(Vector3(-9.5, -0.4, -114.0), Vector3(6.0, 1.0, 280.0), pmat, false)
  _add_box(Vector3(9.5, -0.4, -114.0), Vector3(6.0, 1.0, 280.0), pmat, false)
  _add_box(Vector3(0.0, 1.25, 16.0), Vector3(14.0, 2.5, 2.0), wmat, true)
  _add_box(Vector3(0.0, 1.25, -244.0), Vector3(14.0, 2.5, 2.0), wmat, true)
  for i in 26:
    _add_box(Vector3(0.0, 0.005, -i * 9.5), Vector3(0.18, 0.01, 4.0), ymat, false)
  for z in [-22.0, -74.0, -126.0, -178.0]:
    _add_bump(0.0, z, 10.6)
  for z in [-48.0, -152.0]:
    _add_bump(-2.6, z, 5.2)
  for z in [-100.0, -200.0]:
    _add_bump(2.6, z, 5.2)
  _add_box(Vector3(-5.2, 2.5, goal_z), Vector3(0.8, 5.0, 0.8), gmat, true)
  _add_box(Vector3(5.2, 2.5, goal_z), Vector3(0.8, 5.0, 0.8), gmat, true)
  _add_box(Vector3(0.0, 5.0, goal_z), Vector3(11.2, 0.9, 0.9), gmat, true)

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
    _spawn_prop("res://assets/ready/models/house_%d.glb" % (i % 4), Vector3(-11.2, 0.1, z), PI * 0.5)
    _spawn_prop("res://assets/ready/models/house_%d.glb" % ((i + 2) % 4), Vector3(11.2, 0.1, z), -PI * 0.5)
    _spawn_prop("res://assets/ready/models/tree_%d.glb" % (i % 2), Vector3(-7.6, 0.1, z - 8.5), float(i))
    _spawn_prop("res://assets/ready/models/tree_%d.glb" % ((i + 1) % 2), Vector3(7.6, 0.1, z - 8.5), float(i))
    _spawn_prop("res://assets/ready/models/bush_0.glb", Vector3(-7.2 if i % 2 == 0 else 7.2, 0.1, z + 4.0), 0.0)
