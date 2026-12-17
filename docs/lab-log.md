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
