import json, os, struct, sys, time, zipfile, zlib, urllib.request
RAW = "build/raw_assets"
UA = "WobbleDuoBuilder/1.0"

def dl(url, dest):
  os.makedirs(os.path.dirname(dest), exist_ok=True)
  if os.path.exists(dest) and os.path.getsize(dest) > 512: return
  for i in range(5):
    try:
      req = urllib.request.Request(url, headers={"User-Agent": UA})
      with urllib.request.urlopen(req, timeout=60) as r, open(dest, "wb") as f:
        f.write(r.read())
      if os.path.getsize(dest) > 0:
        print(f"OK {dest} ({os.path.getsize(dest)} B)")
        return
    except Exception as e:
      if i == 4:
        print(f"FAIL {url}: {e}", file=sys.stderr)
        sys.exit(1)
      time.sleep(2 * (i + 1))

def get_json(url):
  for i in range(5):
    try:
      req = urllib.request.Request(url, headers={"User-Agent": UA})
      with urllib.request.urlopen(req, timeout=60) as r:
        return json.loads(r.read().decode("utf-8"))
    except Exception as e:
      if i == 4:
        print(f"FAIL {url}: {e}", file=sys.stderr)
        sys.exit(1)
      time.sleep(2 * (i + 1))

def unzip(zp, out_dir):
  os.makedirs(out_dir, exist_ok=True)
  with zipfile.ZipFile(zp, "r") as z: z.extractall(out_dir)

def fetch_scooter(cat_url):
  cat = get_json(cat_url)
  items = cat if isinstance(cat, list) else cat.get("models", cat.get("items", []))
  hit = None
  for slug in ["modern-commuter-scooter", "mint-green-retro-scooter"]:
    for it in items:
      if slug in json.dumps(it).lower() and it.get("glbUrl"):
        hit = it["glbUrl"]; break
    if hit: break
  if not hit:
    print("Scooter not found in Mint catalog", file=sys.stderr)
    sys.exit(1)
  dl(hit, f"{RAW}/scooter/scooter_raw.glb")

def fetch_ph_tex(aid, prefix):
  data = get_json(f"https://api.polyhaven.com/files/{aid}")
  for k, suf in [("Diffuse", "diff"), ("nor_gl", "nor"), ("arm", "arm")]:
    dl(data[k]["1k"]["jpg"]["url"], f"{RAW}/tex/{prefix}_{suf}.jpg")

def walk_glbs(obj, out):
  if isinstance(obj, str) and obj.endswith(".glb"): out.append(obj)
  elif isinstance(obj, list):
    for v in obj: walk_glbs(v, out)
  elif isinstance(obj, dict):
    f, c = obj.get("file") or obj.get("path") or obj.get("glb"), obj.get("category", "")
    if isinstance(f, str) and f.endswith(".glb"): out.append(f"{c}/{f}" if c and "/" not in f else f)
    for v in obj.values(): walk_glbs(v, out)

def fetch_buildings():
  base = "https://raw.githubusercontent.com/Touhid-HZ/shooter-asset-library/main/"
  glbs = []; walk_glbs(get_json(base + "assets/manifest.json"), glbs)
  houses = [p for p in glbs if "city-suburban" in p.lower() and "building" in p.lower()]
  if len(houses) < 4: houses = [p for p in glbs if "city-suburban" in p.lower() and "fence" not in p.lower()]
  for i in range(4):
    rel = houses[i].lstrip("/")
    dl(base + (rel if rel.startswith("assets/") else "assets/" + rel), f"{RAW}/buildings/house_{i}.glb")

def make_splash(path):
  w, h = 640, 360
  rows = bytearray()
  for y in range(h):
    t = y / float(h - 1)
    r, g, b = int(14 + t * 28), int(22 + t * 24), int(36 + t * 22)
    if 150 <= y <= 162: r, g, b = 245, 165, 35
    elif 163 <= y <= 185: r, g, b = 56, 180, 235
    rows += b"\x00" + bytes([r, g, b]) * w
  def chk(tag, d): return struct.pack(">I", len(d)) + tag + d + struct.pack(">I", zlib.crc32(tag + d) & 0xffffffff)
  raw = b"\x89PNG\r\n\x1a\n" + chk(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 2, 0, 0, 0)) + chk(b"IDAT", zlib.compress(bytes(rows))) + chk(b"IEND", b"")
  with open(path, "wb") as f: f.write(raw)

def main():
  with open("assets/manifest.json") as f: urls = {s["id"]: s["url"] for s in json.load(f)["sources"]}
  fetch_scooter(urls["scooter_cat"])
  dl(urls["driver"], f"{RAW}/riders/driver_raw.glb")
  dl(urls["partner"], f"{RAW}/riders/partner_raw.glb")
  for k in ["furniture", "food", "nature"]:
    zp = f"{RAW}/zips/{k}.zip"; dl(urls[k], zp); unzip(zp, f"{RAW}/{k}")
  fetch_buildings()
  fetch_ph_tex("asphalt_02", "asphalt")
  fetch_ph_tex("concrete_pavement", "pavement")
  make_splash("assets/splash.png")
  print("FETCH_ASSETS_PASS")
if __name__ == "__main__": main()
