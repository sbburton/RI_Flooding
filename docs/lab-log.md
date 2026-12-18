# Lab log

One entry per work session: what I did, what broke, and how I fixed it.

## 2026-12-16

- **Prep counts:** 353 flood polygons (184 in the SFHA), 32,949 Microsoft buildings, 38,602 RIGIS 2022 buildings
- **Did:** set up the project folder; installed Python 3.12 with winget and the VS Code Python extension; made the venv; downloaded FEMA NFHL, Microsoft and RIGIS 2022 footprints and the RIGIS town boundaries; ran `prep/prep_data.py`.
- **Broke:** `.venv\Scripts\python` failed with "command not found" (the VS Code terminal is bash, which strips backslashes). The first venv also landed in the parent `Databricks` folder.
- **Fixed by:** using forward slashes (`.venv/Scripts/python`); deleting the stray venv and recreating it inside `RI_Flooding`.
- **Did (Steps 1 and 2):** signed in to Databricks Free Edition; created schema `workspace.gis_lab` and volume `raw`; uploaded the four Parquet files; loaded them into Delta tables with GEOMETRY columns. Load check: flood 353 (ST_MultiPolygon), buildings 32,949 (ST_Polygon), boundary 1.
- **Broke:** couldn't find the SQL warehouse picker; `gis_lab` didn't show up after `01_setup.sql` returned OK.
- **Fixed by:** the warehouse picker is the **Connect** button in the SQL Editor; schemas are under **Catalog** in the sidebar, not **Workspace** (that's the file browser). The "workspace" in the top right corner is the workspace name, not the catalog.
- **Step 3 results:** 1,611 of 32,949 Microsoft buildings (4.9%) intersect the SFHA; 1,335 (4.1%) have their centroid in it. The 276 in between touch the SFHA line without their center being inside.
- **Puzzled by:** Run all returned 5 result sets, not 4, and result 2 was blank. It's the `CREATE OR REPLACE TABLE ... AS SELECT` in Part 2, which returns only `num_affected_rows` and `num_inserted_rows`, and those were empty.

## 2026-12-17

- **Step 3, Part 5 (footprint share in the SFHA):** of the 1,611 buildings that touch the SFHA, 1,242 have 90% or more of their footprint inside, 95 have 50 to 90%, 164 have 10 to 50%, and 110 have under 10%. 1,337 are at least half inside, within 2 of the centroid count (1,335). The other 274 are mostly outside, and 110 of those barely clip the line.
- **Checked:** recomputed the counts and share groups locally in geopandas. All of them match Databricks.
- **Found:** 6 of the 184 SFHA polygons have small geometry errors, such as self-intersections. Repairing them with `make_valid` didn't change either count.
- **Step 4 (H3 hexagons):** built the `h3_exposure` table at resolution 9. The H3-indexed join gives 1,335 buildings by center point, the same as the plain spatial join in Step 3.
- **Step 6 (map):** built a Leaflet map of the hexagons, then improved it: gray basemap, four hexagon sizes that change with zoom, buildings at street level (orange if they touch the SFHA), the flood zone, the city boundary, and layer switches.
- **Checked:** all four exported files match a separate geopandas rebuild exactly.
- **Found:** 29 of the 58 darkest hexagons on the first map held fewer than 10 buildings, so a high percentage doesn't always mean many buildings.
- **Found:** RIGIS has the 100-year coastal storm with 0 to 7 feet of sea level rise, for the next phase. Its GeoJSON download stores dry ground inside the flood zone as separate polygons instead of holes, so a plain overlap count comes out too high.
- **Planned:** wrote up the open questions in `docs/project-notes.md`. Tested the National Structure Inventory for Warwick: it has 1,328 structures in the SFHA by point, close to the 1,335 by center point here.
- **Broke (Step 3b):** Part 2 failed with "SafeInt overflowed" in `h3_coverash3`. The Databricks Assistant traced it to 1,015 invalid RIGIS outlines and patched Part 2 with `st_buffer(geom, 0)`.
- **Found:** the RIGIS download has only 24 invalid outlines. The other 991 came from `prep_data.py`, which wrote coordinates rounded to 6 decimals (about 10 cm). RIGIS outlines follow the lidar in smaller steps, so rounding made them cross themselves, and in 130 a part collapsed to a single point.
- **Fixed by:** writing the RIGIS file at full precision and repairing the 24 with `make_valid` in prep (each keeps at least 95% of its area). Part 1 now checks that none are invalid. That fixes the cause; the Part 2 patch only reached the H3 step, while Parts 3 and 5 still tested the broken shapes. The other three files came out byte-identical, so earlier results stand.
- **Next:** the volume still holds the old RIGIS file, so a rerun of the fixed Step 3b failed the same way. Upload the fixed file, then rerun Step 3b.

## 2026-12-18

- **Step 3b results:** uploaded the fixed RIGIS file and reran. The comparison matches the local geopandas rebuild exactly. RIGIS has 2,158 of 38,602 footprints in the SFHA (5.6%), against Microsoft's 1,611 of 32,949 (4.9%). Where both sources show a building, they nearly agree (1,593 and 1,556). The gap comes from 602 footprints that only RIGIS has.
- **Spot check:** looked up the smallest RIGIS-only footprints in Google Maps and found only cars and pavement. But that list starts with the smallest shapes (1 to 7 m²), so it was bound to look bad. The typical one is 51 m².
- **Checked again with a random sample:** of 48 RIGIS-only footprints in the SFHA drawn over aerial photos, 22 looked like boats or vehicles, 17 like real houses, garages or sheds, 3 like something else, and 6 were unclear. Nearly all the boats are in boatyards, which sit in the flood zone by nature, so the error isn't spread evenly: it piles up in the places this project counts.
- **Renamed the schema** from `gis_lab` to `ri_flooding`, to match the project. Catalog Explorer can do it in place (SQL can't), and the tables and files moved with it. Every query that spelled out the old name had to change. Reran Step 3b under the new name, and it works.
- **Changed:** Part 6 of Step 3b now lists a random sample instead of the smallest shapes.
