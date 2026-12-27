import json, os, sys, tarfile, time, zipfile, urllib.request
RAW = "build/raw_assets"
UA = "WobbleDuoBuilder/1.0"

def dl(url, dest):
  os.makedirs(os.path.dirname(dest), exist_ok=True)
  if os.path.exists(dest) and os.path.getsize(dest) > 512:
    return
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
      with urllib.request.urlopen(req, timeout=45) as r:
        return json.loads(r.read().decode("utf-8"))
    except Exception as e:
      if i == 4:
        print(f"FAIL {url}: {e}", file=sys.stderr)
        sys.exit(1)
      time.sleep(2 * (i + 1))

def unzip(zp, out_dir):
  os.makedirs(out_dir, exist_ok=True)
  with zipfile.ZipFile(zp, "r") as z:
    z.extractall(out_dir)

def untar(tp, out_dir):
  os.makedirs(out_dir, exist_ok=True)
  with tarfile.open(tp, "r:gz") as t:
    t.extractall(out_dir)

def fetch_ph_tex(aid, prefix):
  data = get_json(f"https://api.polyhaven.com/files/{aid}")
  for k, suf in [("Diffuse", "diff"), ("nor_gl", "nor"), ("arm", "arm")]:
    if k not in data or "1k" not in data[k] or "jpg" not in data[k]["1k"]:
      print(f"Missing PolyHaven {aid}/{k}", file=sys.stderr)
      sys.exit(1)
    dl(data[k]["1k"]["jpg"]["url"], f"{RAW}/tex/{prefix}_{suf}.jpg")

def fetch_ph_sky(aid):
  data = get_json(f"https://api.polyhaven.com/files/{aid}")
  dl(data["hdri"]["1k"]["hdr"]["url"], f"{RAW}/sky/daylight_1k.hdr")

def walk_glbs(obj, out):
  if isinstance(obj, str) and obj.endswith(".glb"):
    out.append(obj)
  elif isinstance(obj, list):
    for v in obj:
      walk_glbs(v, out)
  elif isinstance(obj, dict):
    f = obj.get("file") or obj.get("path") or obj.get("glb")
    c = obj.get("category", "")
    if isinstance(f, str) and f.endswith(".glb"):
      out.append(f"{c}/{f}" if c and "/" not in f else f)
    for v in obj.values():
      walk_glbs(v, out)

def fetch_buildings():
  base = "https://raw.githubusercontent.com/Touhid-HZ/shooter-asset-library/main/"
  m = get_json(base + "assets/manifest.json")
  glbs = []
  walk_glbs(m, glbs)
  houses = [p for p in glbs if "city-suburban" in p.lower() and "building" in p.lower()]
  if len(houses) < 4:
    houses = [p for p in glbs if "city-suburban" in p.lower() and "fence" not in p.lower() and "path" not in p.lower()]
  if len(houses) < 4:
    print("Not enough suburban houses", file=sys.stderr)
    sys.exit(1)
  for i in range(4):
    rel = houses[i].lstrip("/")
    if not rel.startswith("assets/"):
      rel = "assets/" + rel
    dl(base + rel, f"{RAW}/buildings/house_{i}.glb")

def main():
  with open("assets/manifest.json") as f:
    man = json.load(f)
  urls = {s["id"]: s["url"] for s in man["sources"]}
  dl(urls["scooter"], f"{RAW}/zips/scooter.tgz")
  untar(f"{RAW}/zips/scooter.tgz", f"{RAW}/scooter")
  for k in ["riders", "furniture", "food", "nature"]:
    zp = f"{RAW}/zips/{k}.zip"
    dl(urls[k], zp)
    unzip(zp, f"{RAW}/{k}")
  fetch_buildings()
  fetch_ph_tex("asphalt_02", "asphalt")
  fetch_ph_tex("concrete_pavement", "pavement")
  fetch_ph_sky("hausdorf_clear_sky")
  print("FETCH_ASSETS_PASS")

if __name__ == "__main__":
  main()
