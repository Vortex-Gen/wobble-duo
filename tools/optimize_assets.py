import bpy, json, math, os, shutil, sys
from mathutils import Vector, Quaternion
sys.path.insert(0, os.path.dirname(__file__))
from build_props import clear_scene, make_mat, add_box, build_scooter, build_cylinder
RAW, OUT = "build/raw_assets", "assets/ready"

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

def roots(): return [o for o in bpy.data.objects if o.parent is None]

def norm_export(src, out, target):
  clear_scene()
  bpy.ops.import_scene.gltf(filepath=src)
  mn, mx = bounds()
  sc = target / max((mx - mn).z, 0.01)
  for o in roots(): o.scale *= sc
  mn, mx = bounds()
  off = Vector((-(mn.x + mx.x) * 0.5, -(mn.y + mx.y) * 0.5, -mn.z))
  for o in roots(): o.location += off
  downscale_tex()
  os.makedirs(os.path.dirname(out), exist_ok=True)
  bpy.ops.export_scene.gltf(filepath=out, export_format="GLB")
  print(f"EXPORTED {out}", flush=True)

def build_rider(src, out, target_h, j_col, p_col, h_col, drv):
  clear_scene()
  bpy.ops.import_scene.gltf(filepath=src)
  mn, mx = bounds()
  sc = target_h / max(mx.z - mn.z, 0.1)
  for o in roots(): o.scale *= sc
  for o in bpy.data.objects:
    if o.type == "ARMATURE":
      bpy.context.view_layer.objects.active = o
      bpy.ops.object.mode_set(mode="POSE")
      print("BONES:", [pb.name for pb in o.pose.bones], flush=True)
      for pb in o.pose.bones:
        n = pb.name.lower()
        ang = 0.0
        if "thigh" in n or "upleg" in n or "upperleg" in n: ang = -1.32
        elif "shin" in n or "lowerleg" in n or ("leg" in n and "up" not in n): ang = 1.40
        elif "upperarm" in n or "uparm" in n: ang = -1.05 if drv else -0.70
        elif "forearm" in n or "lowerarm" in n: ang = -0.35 if drv else -0.82
        if ang != 0.0:
          ax = (pb.bone.matrix_local.to_3x3().inverted() @ Vector((1, 0, 0))).normalized()
          pb.rotation_mode = "QUATERNION"
          pb.rotation_quaternion = Quaternion(ax, ang)
      bpy.ops.object.mode_set(mode="OBJECT")
  mn, mx = bounds()
  off = Vector((-(mn.x + mx.x) * 0.5, -(mn.y + mx.y) * 0.5, -mn.z))
  for o in roots(): o.location += off
  mn, mx = bounds()
  add_box("Jacket", (0, 0, mx.z - 0.52), (0.34, 0.22, 0.40), make_mat("Jkt", j_col, 0.05, 0.65), (0,0,0), 0.05)
  add_box("Pants", (0, 0.14, 0.24), (0.30, 0.34, 0.22), make_mat("Pnt", p_col, 0.0, 0.78), (0,0,0), 0.04)
  bpy.ops.mesh.primitive_uv_sphere_add(radius=0.14, location=(0, 0, mx.z - 0.09))
  bpy.ops.object.shade_smooth()
  bpy.context.active_object.data.materials.append(make_mat("Hlm", h_col, 0.15, 0.18))
  add_box("Visor", (0, 0.12, mx.z - 0.10), (0.20, 0.08, 0.09), make_mat("Vis", (0.04, 0.05, 0.07), 0.3, 0.08), (0,0,0), 0.02)
  downscale_tex()
  os.makedirs(os.path.dirname(out), exist_ok=True)
  bpy.ops.export_scene.gltf(filepath=out, export_format="GLB", export_animations=False)
  print(f"EXPORTED {out}", flush=True)

def main():
  build_scooter(f"{OUT}/models/scooter.glb")
  m_r = find_file(f"{RAW}/riders", ["regular_male", "superhero_male", "male"], ("hair", "helmet"))
  f_r = find_file(f"{RAW}/riders", ["regular_female", "teen_female", "female"], ("hair", "helmet"))
  build_rider(m_r, f"{OUT}/models/driver.glb", 1.68, (0.14, 0.32, 0.56), (0.12, 0.16, 0.24), (0.90, 0.56, 0.12), True)
  build_rider(f_r, f"{OUT}/models/partner.glb", 1.62, (0.72, 0.24, 0.18), (0.14, 0.16, 0.20), (0.12, 0.62, 0.76), False)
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
  for fn in os.listdir(f"{RAW}/tex"):
    shutil.copy2(f"{RAW}/tex/{fn}", f"{OUT}/tex/{fn}")
  with open("assets/manifest.json") as f:
    req = json.load(f)["required_outputs"]
  miss = [p for p in req if not (os.path.exists(p) and os.path.getsize(p) > 0)]
  if miss:
    print("MISSING ASSETS:", miss, file=sys.stderr)
    sys.exit(1)
  print(f"OPTIMIZE_PASS {len(req)} assets")
if __name__ == "__main__":
  main()
