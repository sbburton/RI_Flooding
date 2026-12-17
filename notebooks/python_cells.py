# Python cells to paste into the Databricks notebook (Steps 5 and 6).
# When the notebook works, export it (File > Export) into this folder.

# --- Step 5: read the result and show the top hexagons ---------------------
df = spark.table("workspace.gis_lab.h3_exposure")
display(df.filter("buildings >= 10").orderBy("sfha_buildings", ascending=False).limit(20))

# --- Step 5: prompt for the Databricks Assistant ---------------------------
# "Write a query on workspace.gis_lab.flood and workspace.gis_lab.buildings that
#  finds buildings within 100 meters of a VE zone but not inside one."
# Check whether it buffered in degrees or meters. If degrees, fix it with
# st_transform to 26919 first, and log it in docs/lab-log.md.

# --- Step 6: export the hexagons as GeoJSON to the volume ------------------
import json

rows = spark.sql("""
  SELECT h3, buildings, sfha_buildings, pct_sfha, h3_boundaryasgeojson(h3) AS g
  FROM workspace.gis_lab.h3_exposure
""").collect()

fc = {"type": "FeatureCollection", "features": [
    {"type": "Feature",
     "geometry": json.loads(r.g),
     "properties": {"h3": str(r.h3),                # H3 IDs are 64-bit; JavaScript needs a string
                    "buildings": r.buildings,
                    "sfha_buildings": r.sfha_buildings,
                    "pct_sfha": float(r.pct_sfha)}}
    for r in rows]}

with open("/Volumes/workspace/gis_lab/raw/h3_exposure.geojson", "w") as f:
    json.dump(fc, f)

# Check: should say 32,949 buildings and 1,611 in the SFHA, the same as Step 3.
print(f"{len(rows)} hexagons, {sum(r.buildings for r in rows):,} buildings, "
      f"{sum(r.sfha_buildings for r in rows):,} in the SFHA")

# Then download h3_exposure.geojson from Catalog Explorer into this project's web/ folder.
