import bpy, json, math, os, shutil, sys
from mathutils import Vector
RAW, OUT = "build/raw_assets", "assets/ready"

def clear_scene():
  if bpy.context.active_object and bpy.context.active_object.mode != "OBJECT":
    bpy.ops.object.mode_set(mode="OBJECT")
  for o in list(bpy.data.objects): bpy.data.objects.remove(o, do_unlink=True)
  for col in [bpy.data.meshes, bpy.data.materials, bpy.data.images, bpy.data.armatures, bpy.data.actions]:
    for it in list(col): col.remove(it)

def make_mat(name, col, met, rgh):
  m = bpy.data.materials.new(name)
  m.use_nodes = True
  bs = m.node_tree.nodes.get("Principled BSDF")
  if bs:
    bs.inputs["Base Color"].default_value = (*col, 1.0)
    bs.inputs["Metallic"].default_value = met
    bs.inputs["Roughness"].default_value = rgh
  return m

def find_file(root, wants, avoids=()):
  hits = []
  for dp, _, fns in os.walk(root):
    for fn in sorted(fns):
      lo = fn.lower()
      if not (lo.endswith(".glb") or lo.endswith(".gltf")) or any(a in lo for a in avoids): continue
      hits.append(os.path.join(dp, fn))
  for w in wants:
    for h in hits:
      if w in os.path.basename(h).lower(): return h
  if not hits: raise FileNotFoundError(f"No model in {root} for {wants}")
  return hits[0]

def downscale_tex(mx=512):
  for img in bpy.data.images:
    try:
      w, h = img.size[0], img.size[1]
      if w > 0 and max(w, h) > mx:
        sc = mx / float(max(w, h))
        img.scale(max(1, int(w * sc)), max(1, int(h * sc)))
      if not img.packed_file and img.filepath: img.pack()
    except Exception: pass

def bounds():
  dg = bpy.context.evaluated_depsgraph_get()
  mn, mx = Vector((1e9, 1e9, 1e9)), Vector((-1e9, -1e9, -1e9))
  for o in bpy.data.objects:
    if o.type != "MESH": continue
    eo = o.evaluated_get(dg)
    for v in eo.data.vertices:
      p = eo.matrix_world @ v.co
      mn.x, mn.y, mn.z = min(mn.x, p.x), min(mn.y, p.y), min(mn.z, p.z)
      mx.x, mx.y, mx.z = max(mx.x, p.x), max(mx.y, p.y), max(mx.z, p.z)
  return mn, mx

def roots():
  return [o for o in bpy.data.objects if o.parent is None]

def norm_export(src, out, target, by_len=False, rot_z=0.0, rack=False):
  clear_scene()
  bpy.ops.import_scene.gltf(filepath=src)
  if rot_z != 0.0:
    for o in roots():
      o.rotation_mode = "XYZ"
      o.rotation_euler.z += rot_z
  mn, mx = bounds()
  sz = mx - mn
  sc = target / max(max(sz.x, sz.y) if by_len else sz.z, 0.01)
  for o in roots(): o.scale *= sc
  mn, mx = bounds()
  off = Vector((-(mn.x + mx.x) * 0.5, -(mn.y + mx.y) * 0.5, -mn.z))
  for o in roots(): o.location += off
  if rack:
    mat = make_mat("RackSteel", (0.18, 0.20, 0.23), 0.85, 0.35)
    for sx, sy, sz2, px, py, pz in [(0.74, 0.72, 0.05, 0, -0.58, 0.54), (0.05, 0.72, 0.06, -0.35, -0.58, 0.58), (0.05, 0.72, 0.06, 0.35, -0.58, 0.58), (0.74, 0.05, 0.06, 0, -0.92, 0.58)]:
      bpy.ops.mesh.primitive_cube_add(size=1.0, location=(px, py, pz))
      ob = bpy.context.active_object
      ob.scale = (sx, sy, sz2)
      ob.data.materials.append(mat)
  downscale_tex()
  os.makedirs(os.path.dirname(out), exist_ok=True)
  bpy.ops.export_scene.gltf(filepath=out, export_format="GLB")
  print(f"EXPORTED {out}", flush=True)

def build_rider(src, out, target_h, helmet_col, is_driver):
  clear_scene()
  bpy.ops.import_scene.gltf(filepath=src)
  mn, mx = bounds()
  sc = target_h / max(mx.z - mn.z, 0.1)
  for o in roots(): o.scale *= sc
  for o in bpy.data.objects:
    if o.type == "ARMATURE":
      bpy.context.view_layer.objects.active = o
      bpy.ops.object.mode_set(mode="POSE")
      for pb in o.pose.bones:
        n = pb.name.lower()
        pb.rotation_mode = "XYZ"
        if "thigh" in n or "upleg" in n: pb.rotation_euler.x = -1.35
        elif "shin" in n or ("leg" in n and "up" not in n): pb.rotation_euler.x = 1.45
        elif "upperarm" in n: pb.rotation_euler.x = -0.95 if is_driver else -0.65
        elif "forearm" in n: pb.rotation_euler.x = -0.35 if is_driver else -0.85
      bpy.ops.object.mode_set(mode="OBJECT")
  mn, mx = bounds()
  off = Vector((-(mn.x + mx.x) * 0.5, -(mn.y + mx.y) * 0.5, -mn.z))
  for o in roots(): o.location += off
  mn, mx = bounds()
  bpy.ops.mesh.primitive_uv_sphere_add(radius=0.14, location=(0.0, 0.0, mx.z - 0.09))
  hlm = bpy.context.active_object
  bpy.ops.object.shade_smooth()
  hlm.data.materials.append(make_mat("Helmet", helmet_col, 0.1, 0.2))
  downscale_tex()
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

def main():
  os.makedirs(f"{OUT}/models", exist_ok=True)
  sc = find_file(f"{RAW}/scooter", ["scooter-moped", "scooter"])
  norm_export(sc, f"{OUT}/models/scooter.glb", 1.88, by_len=True, rot_z=math.pi, rack=True)
  m_r = find_file(f"{RAW}/riders", ["regular_male", "superhero_male", "male"], ("hair", "helmet"))
  f_r = find_file(f"{RAW}/riders", ["regular_female", "teen_female", "female"], ("hair", "helmet"))
  build_rider(m_r, f"{OUT}/models/driver.glb", 1.70, (0.92, 0.56, 0.12), True)
  build_rider(f_r, f"{OUT}/models/partner.glb", 1.63, (0.14, 0.64, 0.78), False)
  norm_export(find_file(f"{RAW}/furniture", ["cardboardboxclosed", "cardboard", "box"]), f"{OUT}/models/cargo_box.glb", 0.30)
  norm_export(find_file(f"{RAW}/furniture", ["kitchenfridge", "fridge", "cabinet"]), f"{OUT}/models/cargo_fridge.glb", 0.54)
  build_cylinder(f"{OUT}/models/cargo_cylinder.glb")
  norm_export(find_file(f"{RAW}/food", ["bottle", "jug", "barrel"]), f"{OUT}/models/cargo_watercan.glb", 0.38)
  norm_export(find_file(f"{RAW}/food", ["cakebirthday", "cake"]), f"{OUT}/models/cargo_cake.glb", 0.24)
  for i in range(4):
    norm_export(f"{RAW}/buildings/house_{i}.glb", f"{OUT}/models/house_{i}.glb", 7.2)
  norm_export(find_file(f"{RAW}/nature", ["tree_oak", "tree_default", "tree_simple", "tree"], ("stump", "log")), f"{OUT}/models/tree_0.glb", 5.4)
  norm_export(find_file(f"{RAW}/nature", ["tree_pine", "tree_fat", "tree_tall", "tree"], ("stump", "log")), f"{OUT}/models/tree_1.glb", 6.0)
  norm_export(find_file(f"{RAW}/nature", ["bush", "shrub"]), f"{OUT}/models/bush_0.glb", 1.1)
  os.makedirs(f"{OUT}/tex", exist_ok=True)
  os.makedirs(f"{OUT}/sky", exist_ok=True)
  for fn in os.listdir(f"{RAW}/tex"):
    shutil.copy2(f"{RAW}/tex/{fn}", f"{OUT}/tex/{fn}")
  shutil.copy2(f"{RAW}/sky/daylight_1k.hdr", f"{OUT}/sky/daylight_1k.hdr")
  with open("assets/manifest.json") as f:
    req = json.load(f)["required_outputs"]
  miss = [p for p in req if not (os.path.exists(p) and os.path.getsize(p) > 0)]
  if miss:
    print("MISSING ASSETS:", miss, file=sys.stderr)
    sys.exit(1)
  print(f"OPTIMIZE_PASS {len(req)} assets")
if __name__ == "__main__":
  main()
