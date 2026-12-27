import bpy, json, math, os, shutil, sys
from mathutils import Vector, Quaternion
sys.path.insert(0, os.path.dirname(__file__))
from build_props import clear_scene, make_mat, add_box, build_cylinder
RAW, OUT = "build/raw_assets", "assets/ready"

def find_file(root, wants, avoids=()):
  hits = [os.path.join(dp, fn) for dp, _, fns in os.walk(root) for fn in sorted(fns) if fn.lower().endswith((".glb", ".gltf")) and not any(a in fn.lower() for a in avoids)]
  for w in wants:
    for h in hits:
      if w in os.path.basename(h).lower(): return h
  return hits[0]

def downscale_tex(mx=512):
  for img in bpy.data.images:
    try:
      w, h = img.size[0], img.size[1]
      if w > 0 and max(w, h) > mx:
        sc = mx / float(max(w, h)); img.scale(max(1, int(w*sc)), max(1, int(h*sc)))
      if not img.packed_file and img.filepath: img.pack()
    except Exception: pass

def all_verts():
  dg = bpy.context.evaluated_depsgraph_get()
  pts = []
  for o in bpy.data.objects:
    if o.type != "MESH": continue
    eo = o.evaluated_get(dg)
    pts.extend(eo.matrix_world @ v.co for v in eo.data.vertices)
  return pts

def bounds():
  pts = all_verts()
  return Vector((min(p.x for p in pts), min(p.y for p in pts), min(p.z for p in pts))), Vector((max(p.x for p in pts), max(p.y for p in pts), max(p.z for p in pts)))

def roots(): return [o for o in bpy.data.objects if o.parent is None]

def build_scooter_glb(src, out, anc_out):
  clear_scene()
  bpy.ops.import_scene.gltf(filepath=src)
  mn, mx = bounds(); pts = all_verts()
  top = [p.y for p in pts if p.z > mn.z + 0.72 * (mx.z - mn.z)]
  if top and (sum(top) / len(top)) < (mn.y + mx.y) * 0.5:
    for o in roots(): o.rotation_mode = "XYZ"; o.rotation_euler.z += math.pi
  mn, mx = bounds(); sz = mx - mn
  sc = 1.92 / max(sz.x, sz.y, 0.1)
  for o in roots(): o.scale *= sc
  mn, mx = bounds()
  off = Vector((-(mn.x + mx.x) * 0.5, -(mn.y + mx.y) * 0.5, -mn.z))
  for o in roots(): o.location += off
  pts = all_verts()
  def top_z(y0, y1, fb):
    zs = [p.z for p in pts if abs(p.x) < 0.22 and y0 <= p.y <= y1 and p.z < 1.0]
    return max(zs) if zs else fb
  dy, py, ry = top_z(-0.05, 0.25, 0.72), top_z(-0.42, -0.06, 0.76), top_z(-0.92, -0.45, 0.74)
  add_box("RackPlate", (0, -0.66, ry + 0.02), (0.64, 0.60, 0.03), make_mat("Rk", (0.14,0.16,0.19), 0.7, 0.4), (0,0,0), 0.01)
  downscale_tex()
  os.makedirs(os.path.dirname(out), exist_ok=True)
  bpy.ops.export_scene.gltf(filepath=out, export_format="GLB")
  with open(anc_out, "w") as f: json.dump({"driver_y": round(dy, 3), "partner_y": round(py, 3), "rack_y": round(ry + 0.035, 3)}, f)

def norm_export(src, out, target):
  clear_scene()
  bpy.ops.import_scene.gltf(filepath=src)
  mn, mx = bounds()
  for o in roots(): o.scale *= target / max((mx - mn).z, 0.01)
  mn, mx = bounds()
  for o in roots(): o.location += Vector((-(mn.x + mx.x) * 0.5, -(mn.y + mx.y) * 0.5, -mn.z))
  downscale_tex()
  os.makedirs(os.path.dirname(out), exist_ok=True)
  bpy.ops.export_scene.gltf(filepath=out, export_format="GLB")

def build_rider(src, out, target_h, h_col, drv):
  clear_scene()
  bpy.ops.import_scene.gltf(filepath=src)
  mn, mx = bounds()
  for o in roots(): o.scale *= target_h / max(mx.z - mn.z, 0.1)
  arm = next((o for o in bpy.data.objects if o.type == "ARMATURE"), None)
  hip_z = 0.72
  if arm:
    bpy.context.view_layer.objects.active = arm
    bpy.ops.object.mode_set(mode="POSE")
    for pb in arm.pose.bones:
      n, ang = pb.name.lower(), 0.0
      if "hips" in n: hip_z = (arm.matrix_world @ pb.head).z
      if "thigh" in n or "upleg" in n or "upperleg" in n: ang = -1.28
      elif "shin" in n or "lowerleg" in n or ("leg" in n and "up" not in n): ang = 1.35
      elif "upperarm" in n or "uparm" in n: ang = -1.05 if drv else -0.72
      elif "forearm" in n or "lowerarm" in n: ang = -0.35 if drv else -0.82
      if ang != 0.0:
        ax = (pb.bone.matrix_local.to_3x3().inverted() @ Vector((1, 0, 0))).normalized()
        pb.rotation_mode = "QUATERNION"; pb.rotation_quaternion = Quaternion(ax, ang)
    bpy.ops.object.mode_set(mode="OBJECT")
    for m in [o for o in bpy.data.objects if o.type == "MESH"]:
      bpy.context.view_layer.objects.active = m
      if m.data.shape_keys: m.shape_key_clear()
      for md in list(m.modifiers):
        if md.type == "ARMATURE": bpy.ops.object.modifier_apply(modifier=md.name)
    bpy.context.view_layer.objects.active = arm
    bpy.ops.object.mode_set(mode="POSE")
    bpy.ops.pose.armature_apply(selected=False)
    bpy.ops.object.mode_set(mode="OBJECT")
    for m in [o for o in bpy.data.objects if o.type == "MESH"]:
      md = m.modifiers.new("Armature", "ARMATURE"); md.object = arm
  mn, mx = bounds()
  off = Vector((-(mn.x + mx.x) * 0.5, -(mn.y + mx.y) * 0.5, -(hip_z - 0.10)))
  for o in roots(): o.location += off
  mn, mx = bounds()
  bpy.ops.mesh.primitive_uv_sphere_add(radius=0.14, location=(0, 0, mx.z - 0.09))
  bpy.ops.object.shade_smooth()
  bpy.context.active_object.data.materials.append(make_mat("Hlm", h_col, 0.2, 0.18))
  add_box("Visor", (0, 0.12, mx.z - 0.10), (0.20, 0.08, 0.09), make_mat("Vis", (0.04,0.05,0.07), 0.3, 0.08), (0,0,0), 0.02)
  downscale_tex()
  os.makedirs(os.path.dirname(out), exist_ok=True)
  bpy.ops.export_scene.gltf(filepath=out, export_format="GLB")

def main():
  build_scooter_glb(f"{RAW}/scooter/scooter_raw.glb", f"{OUT}/models/scooter.glb", f"{OUT}/scooter_anchors.json")
  build_rider(f"{RAW}/riders/driver_raw.glb", f"{OUT}/models/driver.glb", 1.68, (0.90, 0.56, 0.12), True)
  build_rider(f"{RAW}/riders/partner_raw.glb", f"{OUT}/models/partner.glb", 1.62, (0.12, 0.62, 0.76), False)
  norm_export(find_file(f"{RAW}/furniture", ["cardboardboxclosed", "cardboard", "box"]), f"{OUT}/models/cargo_box.glb", 0.30)
  norm_export(find_file(f"{RAW}/furniture", ["kitchenfridge", "fridge", "cabinet"]), f"{OUT}/models/cargo_fridge.glb", 0.54)
  build_cylinder(f"{OUT}/models/cargo_cylinder.glb")
  norm_export(find_file(f"{RAW}/food", ["bottle", "jug", "barrel"]), f"{OUT}/models/cargo_watercan.glb", 0.38)
  norm_export(find_file(f"{RAW}/food", ["cakebirthday", "cake"]), f"{OUT}/models/cargo_cake.glb", 0.24)
  for i in range(4): norm_export(f"{RAW}/buildings/house_{i}.glb", f"{OUT}/models/house_{i}.glb", 7.2)
  norm_export(find_file(f"{RAW}/nature", ["tree_oak", "tree_default", "tree_simple", "tree"], ("stump", "log")), f"{OUT}/models/tree_0.glb", 5.4)
  norm_export(find_file(f"{RAW}/nature", ["tree_pine", "tree_fat", "tree_tall", "tree"], ("stump", "log")), f"{OUT}/models/tree_1.glb", 6.0)
  norm_export(find_file(f"{RAW}/nature", ["bush", "shrub"]), f"{OUT}/models/bush_0.glb", 1.1)
  os.makedirs(f"{OUT}/tex", exist_ok=True)
  for fn in os.listdir(f"{RAW}/tex"): shutil.copy2(f"{RAW}/tex/{fn}", f"{OUT}/tex/{fn}")
  with open("assets/manifest.json") as f: req = json.load(f)["required_outputs"]
  miss = [p for p in req if not (os.path.exists(p) and os.path.getsize(p) > 0)]
  if miss:
    print("MISSING ASSETS:", miss, file=sys.stderr); sys.exit(1)
  print(f"OPTIMIZE_PASS {len(req)} assets")
if __name__ == "__main__": main()
