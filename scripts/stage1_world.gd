extends Node3D

const GOAL_Z := -220.0
const SPAWN_POS := Vector3(0.0, 0.48, 0.0)
const ScooterScript = preload("res://scripts/scooter.gd")
const CargoScript = preload("res://scripts/cargo_manager.gd")
const CamScript = preload("res://scripts/chase_camera.gd")
const HudScript = preload("res://scripts/stage1_hud.gd")

var scooter: RigidBody3D
var cargo: Node3D
var cam_rig: Node3D
var hud: CanvasLayer
var finished: bool = false
var stress_mode: bool = false
var _elapsed: float = 0.0
var _forced_steer: float = 0.0
var _forced_throttle: float = 0.0

func _ready() -> void:
  _setup_sky_light()
  _build_track()
  scooter = ScooterScript.new()
  scooter.name = "Scooter"
  add_child(scooter)
  cargo = CargoScript.new()
  cargo.name = "CargoManager"
  add_child(cargo)
  cargo.spawn_all(SPAWN_POS)
  cam_rig = CamScript.new()
  cam_rig.name = "ChaseCamera"
  cam_rig.target = scooter
  add_child(cam_rig)
  hud = HudScript.new()
  hud.name = "Stage1Hud"
  hud.reset_requested.connect(reset_run)
  add_child(hud)
  reset_run()

func _setup_sky_light() -> void:
  var we := WorldEnvironment.new()
  var env := Environment.new()
  env.background_mode = Environment.BG_SKY
  var sky := Sky.new()
  sky.sky_material = ProceduralSkyMaterial.new()
  env.sky = sky
  env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
  we.environment = env
  add_child(we)
  var sun := DirectionalLight3D.new()
  sun.rotation_degrees = Vector3(-48.0, 30.0, 0.0)
  sun.shadow_enabled = true
  add_child(sun)

func _add_wall(pos: Vector3, sz: Vector3, col: Color) -> void:
  var sb := StaticBody3D.new()
  sb.collision_layer = 1
  sb.position = pos
  var mi := MeshInstance3D.new()
  var bm := BoxMesh.new()
  bm.size = sz
  var sm := StandardMaterial3D.new()
  sm.albedo_color = col
  sm.roughness = 0.85
  bm.material = sm
  mi.mesh = bm
  sb.add_child(mi)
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
  sm.albedo_color = Color(0.95, 0.68, 0.10)
  sm.roughness = 0.6
  bm_or_cm_unused := true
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

func _build_track() -> void:
  _add_wall(Vector3(0.0, -1.0, -114.0), Vector3(22.0, 2.0, 280.0), Color(0.24, 0.26, 0.29))
  _add_wall(Vector3(-10.75, 1.25, -114.0), Vector3(1.5, 2.5, 280.0), Color(0.75, 0.28, 0.24))
  _add_wall(Vector3(10.75, 1.25, -114.0), Vector3(1.5, 2.5, 280.0), Color(0.75, 0.28, 0.24))
  _add_wall(Vector3(0.0, 1.25, 16.0), Vector3(22.0, 2.5, 2.0), Color(0.45, 0.48, 0.52))
  _add_wall(Vector3(0.0, 1.25, -244.0), Vector3(22.0, 2.5, 2.0), Color(0.45, 0.48, 0.52))
  for i in 22:
    var stripe := MeshInstance3D.new()
    var bm := BoxMesh.new()
    bm.size = Vector3(0.24, 0.01, 4.5)
    var sm := StandardMaterial3D.new()
    sm.albedo_color = Color(0.92, 0.92, 0.92)
    bm.material = sm
    stripe.mesh = bm
    stripe.position = Vector3(0.0, 0.005, -i * 10.5)
    add_child(stripe)
  for z in [-22.0, -74.0, -126.0, -178.0]:
    _add_bump(0.0, z, 19.6)
  for z in [-48.0, -152.0]:
    _add_bump(-4.8, z, 9.5)
  for z in [-100.0, -200.0]:
    _add_bump(4.8, z, 9.5)
  _add_wall(Vector3(-6.5, 2.5, GOAL_Z), Vector3(1.0, 5.0, 1.0), Color(0.18, 0.72, 0.36))
  _add_wall(Vector3(6.5, 2.5, GOAL_Z), Vector3(1.0, 5.0, 1.0), Color(0.18, 0.72, 0.36))
  _add_wall(Vector3(0.0, 5.0, GOAL_Z), Vector3(14.0, 1.0, 1.0), Color(0.18, 0.72, 0.36))
  var goal := Area3D.new()
  goal.collision_layer = 0
  goal.collision_mask = 2
  goal.position = Vector3(0.0, 2.0, GOAL_Z)
  var gs := CollisionShape3D.new()
  var gb := BoxShape3D.new()
  gb.size = Vector3(12.0, 4.0, 3.0)
  gs.shape = gb
  goal.add_child(gs)
  goal.body_entered.connect(_on_goal_entered)
  add_child(goal)

func _physics_process(delta: float) -> void:
  if not stress_mode and not finished:
    _elapsed += delta
  if stress_mode:
    scooter.steer_input = _forced_steer
    scooter.throttle_input = _forced_throttle
    scooter.brake_input = 0.0
  else:
    var sl: bool = hud.steer_left or Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT)
    var sr: bool = hud.steer_right or Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT)
    var gas: bool = hud.gas_held or Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP)
    var brk: bool = hud.brake_held or Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN)
    scooter.steer_input = float(sl) - float(sr)
    scooter.throttle_input = 1.0 if gas else 0.0
    scooter.brake_input = 1.0 if brk else 0.0
    if Input.is_key_pressed(KEY_R):
      reset_run()
    if not scooter.global_position.is_finite() or scooter.global_position.y < -2.0 or absf(scooter.global_position.x) > 13.0:
      reset_run()
    cargo.clamp_out_of_bounds()
  var left := cargo.count_on_rack(scooter.global_position)
  hud.update_hud(scooter.speed_kmh, left, -scooter.global_position.z, -GOAL_Z)

func _on_goal_entered(body: Node3D) -> void:
  if body != scooter or finished or stress_mode:
    return
  finished = true
  hud.show_finished(cargo.count_on_rack(scooter.global_position), _elapsed)

func reset_run() -> void:
  reset_run_at(SPAWN_POS, Vector3.ZERO)

func reset_run_at(pos: Vector3, vel: Vector3) -> void:
  finished = false
  _elapsed = 0.0
  hud.hide_finished()
  scooter.reset_scooter(pos, vel)
  cargo.reset_cargo(pos, vel)
  cam_rig.snap_to_target()

func set_forced_input(steer: float, throttle: float) -> void:
  _forced_steer = steer
  _forced_throttle = throttle
