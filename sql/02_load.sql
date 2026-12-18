-- Step 2: Load data
-- Turn each Parquet file into a Delta table with a GEOMETRY column (SRID 4326).

CREATE OR REPLACE TABLE workspace.ri_flooding.flood AS
SELECT * EXCEPT (wkt), st_geomfromwkt(wkt, 4326) AS geom
FROM read_files('/Volumes/workspace/ri_flooding/raw/warwick_flood.parquet', format => 'parquet');

CREATE OR REPLACE TABLE workspace.ri_flooding.buildings AS
SELECT * EXCEPT (wkt), st_geomfromwkt(wkt, 4326) AS geom
FROM read_files('/Volumes/workspace/ri_flooding/raw/warwick_buildings.parquet', format => 'parquet');

CREATE OR REPLACE TABLE workspace.ri_flooding.boundary AS
SELECT st_geomfromwkt(wkt, 4326) AS geom
FROM read_files('/Volumes/workspace/ri_flooding/raw/warwick_boundary.parquet', format => 'parquet');

-- Check the load. Counts should match what prep/prep_data.py printed.
SELECT 'flood' AS t, count(*) AS n, min(st_geometrytype(geom)) AS geom_type FROM workspace.ri_flooding.flood
UNION ALL
SELECT 'buildings', count(*), min(st_geometrytype(geom)) FROM workspace.ri_flooding.buildings
UNION ALL
SELECT 'boundary', count(*), min(st_geometrytype(geom)) FROM workspace.ri_flooding.boundary;
