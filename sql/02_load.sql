-- Module 2: Load data
-- Turn each Parquet file into a Delta table with a GEOMETRY column (SRID 4326).

CREATE OR REPLACE TABLE workspace.gis_lab.flood AS
SELECT * EXCEPT (wkt), st_geomfromwkt(wkt, 4326) AS geom
FROM read_files('/Volumes/workspace/gis_lab/raw/warwick_flood.parquet', format => 'parquet');

CREATE OR REPLACE TABLE workspace.gis_lab.buildings AS
SELECT * EXCEPT (wkt), st_geomfromwkt(wkt, 4326) AS geom
FROM read_files('/Volumes/workspace/gis_lab/raw/warwick_buildings.parquet', format => 'parquet');

CREATE OR REPLACE TABLE workspace.gis_lab.boundary AS
SELECT st_geomfromwkt(wkt, 4326) AS geom
FROM read_files('/Volumes/workspace/gis_lab/raw/warwick_boundary.parquet', format => 'parquet');

-- Check the load. Counts should match what prep/prep_data.py printed.
SELECT 'flood' AS t, count(*) AS n, min(st_geometrytype(geom)) AS geom_type FROM workspace.gis_lab.flood
UNION ALL
SELECT 'buildings', count(*), min(st_geometrytype(geom)) FROM workspace.gis_lab.buildings
UNION ALL
SELECT 'boundary', count(*), min(st_geometrytype(geom)) FROM workspace.gis_lab.boundary;
