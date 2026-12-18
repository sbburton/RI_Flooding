# Building flood exposure in Warwick, Rhode Island

**Question:** How many buildings in Warwick, RI sit in FEMA's 1% annual chance floodplain (the Special Flood Hazard Area, or SFHA), and where do they cluster?

**Answer:** 1,611 of 32,949 building footprints (4.9%) touch the SFHA. The biggest clusters are around Oakland Beach and Warwick Cove, and around Conimicut Point. On the zoomed-out map, 10 of the 165 hexagons hold 66% of these buildings.

**[Open the interactive map](https://sbburton.github.io/RI_Flooding/web/)**

![Map of Warwick with hexagons shaded by the share of buildings in the floodplain. The darkest areas are along the shoreline.](docs/map-city.png)

Zoomed in, the map shows each building. Orange ones touch the flood zone, shown in teal:

![Street-level map of Oakland Beach with buildings in the flood zone in orange and other buildings in gray.](docs/map-street.png)

## Why

I live near the shoreline in Warwick, and I wanted to know how flooding affects the housing stock here. This project sets a baseline: which buildings are in FEMA's mapped floodplain today, using building footprints from two sources and dates. From there, I plan to model how climate change could increase that exposure, and what it could mean for planning and insurance in the city.

## Results

| Measure | Buildings | Share of all buildings |
| --- | --- | --- |
| Any part of the footprint touches the SFHA | 1,611 | 4.9% |
| Center point is in the SFHA | 1,335 | 4.1% |
| At least 90% of the footprint is in the SFHA | 1,242 | 3.8% |
| Touches the SFHA, but less than 10% is inside | 110 | 0.3% |

These use Microsoft's building footprints.

### Does the building data change the answer?

| Building data | Footprints | Touch the SFHA | Share |
| --- | --- | --- | --- |
| Microsoft (undated) | 32,949 | 1,611 | 4.9% |
| RIGIS 2022 (from lidar) | 38,602 | 2,158 | 5.6% |

RIGIS counts 547 more, but much of that gap isn't buildings. Where both sources show a building, the counts nearly agree: 1,593 in Microsoft and 1,556 in RIGIS. The gap comes from 602 footprints that only RIGIS has. In a random sample of 48 of those, compared with aerial photos, 22 looked like boats or vehicles, mostly in boatyards. Another 17 looked like real houses, garages or sheds, and the other 9 were something else or unclear.

## Method and limits

**Method**
- The data is clipped to Warwick locally in Python, then loaded into Databricks. The spatial joins run there in SQL.
- "In the floodplain" depends on the definition, so buildings are counted by any overlap, by center point and by share of footprint.
- The counts were recomputed separately in geopandas, and they match the Databricks results exactly.
- Buildings are grouped by center point into H3 hexagons, to show where exposure clusters. The map uses four sizes, from about 185 acres down to half an acre.
- Running the center-point count a second way, by matching H3 cells first, also gives 1,335.
- Shapes are stored as longitude and latitude (EPSG 4326). Areas in acres and square feet are measured in UTM zone 19N (EPSG 26919).

**Limits**
- **Exposure isn't risk.** There are no first-floor elevations or flood depths here, so a building in the SFHA could still sit above the flood level.
- **A footprint isn't always a home.** It can be a garage, a shed or a business.
- **The Microsoft footprints have no dates.** The Rhode Island file doesn't say when its imagery was taken, so newer buildings may be missing.
- **The RIGIS 2022 footprints come from automated lidar processing.** They include things that aren't buildings, such as boats and vehicles. The check here was a small sample, and the photos may be from a different year than the lidar.
- **Small overlaps may not be real.** A building that barely touches the SFHA could just be the two datasets not lining up.
- **Dark hexagons can hold few buildings.** They show a percentage, so one building out of one counts as 100%. Hover over a hexagon to see the count.
- **This is today's map.** FEMA's floodplain doesn't account for future sea level rise.
- A few buildings on the town line are counted even though they're partly outside Warwick.

## Tools

- Databricks Free Edition: Unity Catalog, Delta tables and a serverless SQL warehouse
- Spatial SQL: `st_intersects`, `st_contains`, `st_intersection`, `st_transform`
- H3 hexagons: `h3_longlatash3`, `h3_coverash3`
- Leaflet and h3-js for the web map
- Python with geopandas for local prep

## Data

The raw data isn't in this repo, only the finished map layers in `web/`. Download each layer into `data/raw` and unzip it there.

| Layer | Source | Date | File |
| --- | --- | --- | --- |
| Flood zones | [FEMA Map Service Center](https://msc.fema.gov/portal/advanceSearch): Search All Products > Rhode Island > National Flood Hazard Layer | Released 2026-06-22 | `NFHL_44_<date>.gdb`, layer `S_FLD_HAZ_AR` |
| Buildings | [Microsoft US Building Footprints](https://github.com/microsoft/USBuildingFootprints) | Not given | `RhodeIsland.geojson` |
| Buildings, second source | [RIGIS Building Footprints (2022)](https://www.rigis.org/datasets/58445d31693b4f80846c6f0e837c2859), from the 2022 statewide lidar | 2022 | `FACILITY_Building_Footprints_2022*` |
| Town boundary | [RIGIS Municipalities (1997)](https://www.rigis.org/datasets/9993ee194a024b21bfa6ae286de0d1f6) | 1997 | a shapefile or GeoJSON with "municipal" in the name |

## How to rerun

You need Python 3.12 and a Databricks workspace.

| Step | Where | What to run |
| --- | --- | --- |
| Set up Python | PC, project folder | `python -m venv .venv`, `.venv\Scripts\activate`, `pip install -r requirements.txt` |
| Prep the data | PC | `python prep/prep_data.py` (writes to `data/out`) |
| 1. Set up the workspace | Databricks SQL Editor | `sql/01_setup.sql`, then upload the Parquet files in `data/out` to the volume |
| 2. Load the data | SQL Editor | `sql/02_load.sql` |
| 3. Count buildings in the SFHA | SQL Editor | `sql/03_spatial_sql.sql` |
| 4. Group the results into hexagons | SQL Editor | `sql/04_h3.sql` |
| 6. Build the map layers | SQL Editor | `sql/06_map_layers.sql` |
| Export the layers | Databricks notebook | the Step 6 cell in `notebooks/python_cells.py`, then download the four files into `web/` |
| Open the map | PC | `cd web`, `python -m http.server 8000`, then go to http://localhost:8000 |

## Next

- [x] Step 3b: compare the Microsoft footprints with RIGIS 2022
- [ ] Step 5: put the analysis in a scheduled notebook
- [ ] Estimate what a 100-year storm would cost, using building values and flood depths
- [ ] Model how sea level rise could increase the number of exposed buildings and the cost

The [project notes](docs/project-notes.md) cover the open questions, and where the data to answer them could come from.

## License and credits

The code is under the [MIT License](LICENSE). The data keeps its own terms ([details for the map files](web/DATA-LICENSE.md)):
- **Flood zones:** FEMA National Flood Hazard Layer, a US government work in the public domain
- **Buildings:** Microsoft, under the [Open Database License (ODbL)](https://opendatacommons.org/licenses/odbl/)
- **Town boundary and 2022 buildings:** Rhode Island Geographic Information System (RIGIS). RIGIS credits the boundary to the Rhode Island Department of Transportation, and the buildings to USGS and Fugro.
