extends Node3D

const GOAL_Z := -220.0
const SPAWN_POS := Vector3(0.0, 0.20, 0.0)
const EnvScript = preload("res://scripts/stage2_env.gd")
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
  var env_node := EnvScript.new()
  env_node.name = "ColonyEnv"
  add_child(env_node)
  env_node.build_lane(GOAL_Z)
  _add_goal_area()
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

func _add_goal_area() -> void:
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
  var left: int = cargo.count_on_rack(scooter.global_position)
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
