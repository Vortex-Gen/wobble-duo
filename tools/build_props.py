import bpy, math, os

def clear_scene():
  if bpy.context.active_object and bpy.context.active_object.mode != "OBJECT":
    bpy.ops.object.mode_set(mode="OBJECT")
  for o in list(bpy.data.objects): bpy.data.objects.remove(o, do_unlink=True)
  for col in [bpy.data.meshes, bpy.data.materials, bpy.data.images, bpy.data.armatures, bpy.data.actions]:
    for it in list(col): col.remove(it)

def make_mat(name, col, met, rgh, emit=0.0):
  m = bpy.data.materials.new(name)
  m.use_nodes = True
  bs = m.node_tree.nodes.get("Principled BSDF")
  if bs:
    bs.inputs["Base Color"].default_value = (*col, 1.0)
    bs.inputs["Metallic"].default_value = met
    bs.inputs["Roughness"].default_value = rgh
    if emit > 0 and "Emission Strength" in bs.inputs:
      bs.inputs["Emission Color"].default_value = (*col, 1.0)
      bs.inputs["Emission Strength"].default_value = emit
  return m

def add_box(name, loc, sz, mat, rot=(0,0,0), bev=0.0, parent=None):
  bpy.ops.mesh.primitive_cube_add(size=1.0, location=loc, rotation=rot)
  ob = bpy.context.active_object
  ob.name, ob.scale = name, sz
  ob.data.materials.append(mat)
  if bev > 0:
    bpy.ops.object.transform_apply(scale=True)
    bv = ob.modifiers.new("Bevel", "BEVEL")
    bv.width, bv.segments = bev, 2
    bpy.ops.object.shade_smooth()
  if parent: ob.parent = parent
  return ob

def add_cyl(name, loc, r, d, mat, rot=(0,0,0), parent=None):
  bpy.ops.mesh.primitive_cylinder_add(vertices=20, radius=r, depth=d, location=loc, rotation=rot)
  ob = bpy.context.active_object
  ob.name = name
  ob.data.materials.append(mat)
  bpy.ops.object.shade_smooth()
  if parent: ob.parent = parent
  return ob

def _wheel(name, loc, rub, rim):
  bpy.ops.mesh.primitive_torus_add(major_radius=0.165, minor_radius=0.055, location=loc, rotation=(0, math.pi*0.5, 0))
  t = bpy.context.active_object
  t.name = name
  t.data.materials.append(rub)
  bpy.ops.object.shade_smooth()
  add_cyl(name+"_Rim", loc, 0.125, 0.08, rim, (0, 0, 0), t)
  t.children[0].location = (0, 0, 0)

def build_scooter(out):
  clear_scene()
  paint = make_mat("TealPaint", (0.09, 0.42, 0.56), 0.35, 0.22)
  dark = make_mat("DarkTrim", (0.08, 0.09, 0.11), 0.1, 0.72)
  seat = make_mat("SeatLeather", (0.16, 0.11, 0.09), 0.05, 0.65)
  chr_m = make_mat("Chrome", (0.78, 0.80, 0.84), 0.90, 0.20)
  rub = make_mat("Rubber", (0.05, 0.05, 0.06), 0.0, 0.85)
  lamp = make_mat("HeadLamp", (1.0, 0.95, 0.82), 0.1, 0.1, 2.5)
  add_box("Floor", (0, 0.14, 0.18), (0.44, 0.62, 0.10), dark, (0,0,0), 0.02)
  add_box("Apron", (0, 0.46, 0.50), (0.44, 0.22, 0.66), paint, (-0.28,0,0), 0.04)
  add_box("Fender", (0, 0.64, 0.36), (0.20, 0.32, 0.08), paint, (-0.30,0,0), 0.02)
  add_box("BodyRear", (0, -0.32, 0.40), (0.48, 0.82, 0.32), paint, (0,0,0), 0.07)
  add_box("SeatD", (0, -0.06, 0.55), (0.32, 0.44, 0.12), seat, (-0.06,0,0), 0.04)
  add_box("SeatP", (0, -0.34, 0.59), (0.34, 0.34, 0.12), seat, (0.04,0,0), 0.04)
  add_box("RackDeck", (0, -0.58, 0.54), (0.72, 0.68, 0.04), dark, (0,0,0), 0.01)
  for lx, ly, sx, sy in [(-0.34,-0.58,0.04,0.68),(0.34,-0.58,0.04,0.68),(0,-0.90,0.72,0.04)]:
    add_box("RackRail", (lx, ly, 0.57), (sx, sy, 0.04), chr_m)
  add_cyl("Exhaust", (0.25, -0.44, 0.25), 0.055, 0.56, chr_m, (math.pi*0.5, 0, 0))
  add_cyl("Headlight", (0, 0.58, 0.84), 0.08, 0.06, lamp, (math.pi*0.42, 0, 0))
  fork = bpy.data.objects.new("FrontFork", None)
  bpy.context.collection.objects.link(fork)
  fork.location = (0, 0.52, 0.58)
  add_cyl("SteerStem", (0, 0, 0.02), 0.032, 0.72, chr_m, (-0.28,0,0), fork)
  add_cyl("Handlebar", (0, -0.06, 0.36), 0.018, 0.68, dark, (0, math.pi*0.5, 0), fork)
  add_box("MirrorL", (-0.30, -0.02, 0.48), (0.11, 0.03, 0.07), chr_m, (0,0,0), 0.01, fork)
  add_box("MirrorR", (0.30, -0.02, 0.48), (0.11, 0.03, 0.07), chr_m, (0,0,0), 0.01, fork)
  _wheel("WheelFront", (0, 0.68, 0.22), rub, chr_m)
  _wheel("WheelRear", (0, -0.62, 0.22), rub, chr_m)
  os.makedirs(os.path.dirname(out), exist_ok=True)
  bpy.ops.export_scene.gltf(filepath=out, export_format="GLB")
  print(f"EXPORTED {out}", flush=True)

def build_cylinder(out):
  clear_scene()
  bpy.ops.mesh.primitive_cylinder_add(vertices=24, radius=0.15, depth=0.34, location=(0, 0, 0.20))
  bpy.ops.object.shade_smooth()
  bpy.ops.mesh.primitive_uv_sphere_add(segments=24, ring_count=12, radius=0.15, location=(0, 0, 0.36))
  bpy.ops.object.shade_smooth()
  bpy.ops.mesh.primitive_cylinder_add(vertices=20, radius=0.10, depth=0.08, location=(0, 0, 0.49))
  mat = make_mat("GasRed", (0.76, 0.14, 0.12), 0.45, 0.38)
  for o in bpy.data.objects:
    if o.type == "MESH": o.data.materials.append(mat)
  os.makedirs(os.path.dirname(out), exist_ok=True)
  bpy.ops.export_scene.gltf(filepath=out, export_format="GLB")
  print(f"EXPORTED {out}", flush=True)
