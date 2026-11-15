"""Import the public-domain Natural Earth coastline as compact game polygons."""
import json
import math
from pathlib import Path
from urllib.request import urlopen

ROOT = Path(__file__).resolve().parents[1]
SOURCE = "https://raw.githubusercontent.com/nvkelso/natural-earth-vector/master/geojson/ne_110m_land.geojson"

def simplify(points, tolerance):
    if len(points) < 3:
        return points
    a, b = points[0], points[-1]
    dx, dy = b[0] - a[0], b[1] - a[1]
    length = math.hypot(dx, dy)
    distances = [abs(dy * p[0] - dx * p[1] + b[0] * a[1] - b[1] * a[0]) / length if length else math.dist(a, p) for p in points]
    index = max(range(len(points)), key=distances.__getitem__)
    if distances[index] <= tolerance:
        return [a, b]
    return simplify(points[:index + 1], tolerance)[:-1] + simplify(points[index:], tolerance)

data = json.loads(urlopen(SOURCE, timeout=30).read())
polygons = []
for feature in data["features"]:
    geometry = feature["geometry"]
    groups = geometry["coordinates"] if geometry["type"] == "MultiPolygon" else [geometry["coordinates"]]
    for rings in groups:
        # Antarctica is preserved; lakes are represented independently in the game.
        points = simplify(rings[0], .35)
        if len(points) < 4:
            continue
        polygons.append([[round((lon + 180) / 360, 6), round((90 - lat) / 180, 6)] for lon, lat in points[:-1]])
(ROOT / "data" / "earth_land.json").write_text(json.dumps({"source": SOURCE, "license": "Public domain — Natural Earth", "polygons": polygons}, separators=(",", ":")), encoding="utf-8")
print(f"Earth coast: {len(polygons)} polygons, {sum(map(len, polygons))} vertices")
