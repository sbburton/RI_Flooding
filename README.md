# Warwick flood exposure

**Question:** How many buildings in Warwick, RI sit in FEMA's 1% annual chance floodplain (the Special Flood Hazard Area), and where do they cluster?

**Answer:** 1,611 of 32,949 Microsoft building footprints (4.9%) touch the SFHA. Counting by building centroid gives 1,335 (4.1%). Of the 1,611, 1,242 have 90% or more of their footprint inside the SFHA, and 110 have less than 10%.

**Second source (in progress):** the same count with RIGIS's 2022 lidar-derived footprints, to see how much the choice of building data changes the answer.

The analysis runs inside Databricks: spatial SQL joins, H3 roll-ups, and a Leaflet map on top. The data and the analysis stay in the warehouse, and only the results go out to a map.

## Stack

- Databricks Free Edition: Unity Catalog, serverless SQL warehouse, notebooks, jobs, Databricks Assistant
- Spatial SQL (`st_intersects`, `st_contains`, `st_transform`) and H3 (`h3_longlatash3`, `h3_coverash3`)
- Python with geopandas for local prep
- Leaflet for the map

## Data

Download each into `data/raw` and unzip it there.

| Layer | Source | File |
| --- | --- | --- |
| Flood zones | [FEMA Map Service Center](https://msc.fema.gov/portal/advanceSearch): Search All Products > Rhode Island > National Flood Hazard Layer | `NFHL_44_<date>.gdb`, layer `S_FLD_HAZ_AR` |
| Buildings | [Microsoft US Building Footprints](https://github.com/microsoft/USBuildingFootprints) | `RhodeIsland.geojson` |
| Town boundary | [RIGIS](https://www.rigis.org): municipal boundaries | a shapefile or GeoJSON with "municipal" in the name |
| Buildings, second source (optional) | [RIGIS](https://www.rigis.org): FACILITY Building Footprints 2022, derived from the 2022 statewide lidar | `FACILITY_Building_Footprints_2022*.geojson` |

The raw data isn't in this repo. Download it from the sources above.

**Credits:** flood zones from FEMA's National Flood Hazard Layer (a US government work, public domain). Building footprints from Microsoft, licensed under the [Open Database License (ODbL)](https://opendatacommons.org/licenses/odbl/). Town boundary and 2022 building footprints from the Rhode Island Geographic Information System (RIGIS).

## How to rerun

| Step | Where | File |
| --- | --- | --- |
| Set up Python | PC, project folder | `python -m venv .venv`, `.venv\Scripts\activate`, `pip install -r requirements.txt` |
| Prep the data | PC | `python prep/prep_data.py` (writes `data/out`) |
| Module 1: Workspace setup | Databricks SQL Editor | `sql/01_setup.sql`, then upload `data/out/*` to the volume |
| Module 2: Load data | SQL Editor | `sql/02_load.sql` |
| Module 3: Spatial SQL | SQL Editor | `sql/03_spatial_sql.sql` |
| Module 3b (optional): Compare footprint sources | SQL Editor | `sql/03b_compare_footprints.sql` |
| Module 4: H3 aggregation | SQL Editor | `sql/04_h3.sql` |
| Module 5: Notebook, Assistant, job | Databricks notebook | the SQL files above plus `notebooks/python_cells.py` |
| Module 6: Map | Notebook, then PC | export cell in `notebooks/python_cells.py`, then `cd web` and `python -m http.server 8000` |

## Status

- [x] Data prep: clip FEMA flood zones and building footprints to Warwick (local Python)
- [x] Modules 1 and 2: load into Delta tables with GEOMETRY columns
- [x] Module 3: count buildings in the SFHA, by intersects, centroid and share of footprint
- [ ] Module 4: H3 roll-up, hot spots, H3-indexed join
- [ ] Module 6: map of the hexagons
- [ ] Module 3b: Microsoft vs RIGIS 2022 footprints
- [ ] Module 5: notebook, Databricks Assistant, scheduled job
