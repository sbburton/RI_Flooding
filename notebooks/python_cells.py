# Python cells to paste into the Databricks notebook (Steps 5 and 6).
# The Step 5 cells are a draft and haven't been run yet. The Step 6 cell has.

# --- Step 5: read the result and show the top hexagons ---------------------
df = spark.table("workspace.ri_flooding.h3_exposure")
display(df.filter("buildings >= 10").orderBy("sfha_buildings", ascending=False).limit(20))

# --- Step 5: prompt for the Databricks Assistant ---------------------------
# "Write a query on workspace.ri_flooding.flood and workspace.ri_flooding.buildings that
#  finds buildings within 100 meters of a VE zone but not inside one."
# Check whether it buffered in degrees or meters. If degrees, fix it with
# st_transform to 26919 first, and log it in docs/lab-log.md.

# --- Step 6: export the map layers to the volume -----------------------------
import json

OUT = "/Volumes/workspace/ri_flooding/raw/"

def trim(coords, digits):
    """Round coordinates to keep the files small (6 digits is about 10 cm, 5 about 1 m)."""
    if isinstance(coords, (int, float)):
        return round(coords, digits)
    return [trim(c, digits) for c in coords]

def save(name, data):
    with open(OUT + name, "w") as f:
        json.dump(data, f, separators=(",", ":"))

def features(rows, props, digits):
    out = []
    for r in rows:
        g = json.loads(r.geojson)
        out.append({"type": "Feature", "properties": props(r),
                    "geometry": {"type": g["type"], "coordinates": trim(g["coordinates"], digits)}})
    return {"type": "FeatureCollection", "features": out}

# Hexagons: only cell IDs and counts. The map works out each shape from its ID.
sizes = {}
for r in spark.table("workspace.ri_flooding.h3_exposure_multi").collect():
    sizes.setdefault(str(r.res), []).append([r.h3, r.buildings, r.sfha_buildings])
save("h3_exposure.json", sizes)

buildings = spark.table("workspace.ri_flooding.map_buildings").collect()
save("buildings.geojson", features(buildings, lambda r: {"sfha": r.in_sfha, "pct": r.pct_inside}, 6))

sfha = spark.table("workspace.ri_flooding.map_sfha").collect()
save("sfha.geojson", features(sfha, lambda r: {"zone": r.zone}, 5))

boundary = spark.table("workspace.ri_flooding.map_boundary").collect()
save("boundary.geojson", features(boundary, lambda r: {"name": "Warwick"}, 5))

# Check: 32,949 buildings and 1,611 in the SFHA on every line, the same as Step 3.
for res in sorted(sizes, key=int):
    print(f"Resolution {res}: {len(sizes[res]):,} hexagons, {sum(c[1] for c in sizes[res]):,} buildings, "
          f"{sum(c[2] for c in sizes[res]):,} in the SFHA")
print(f"Buildings: {len(buildings):,}, {sum(r.in_sfha for r in buildings):,} in the SFHA")
print(f"Flood zone polygons: {len(sfha)} (should be 184)")
print(f"City boundary: {len(boundary)} (should be 1)")

# Then download the four files from Catalog Explorer into this project's web/ folder.
