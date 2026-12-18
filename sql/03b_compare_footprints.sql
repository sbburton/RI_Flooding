-- Step 3b (optional): Compare footprint sources
-- Microsoft US Building Footprints vs RIGIS 2022 (derived from the 2022 statewide lidar).
-- Same question, two sources: do they agree on how many Warwick buildings sit in the SFHA?
-- Run after 03_spatial_sql.sql. Needs data/out/warwick_buildings_rigis.parquet uploaded to the volume.

-- Part 1. Load the RIGIS footprints
CREATE OR REPLACE TABLE workspace.ri_flooding.buildings_rigis AS
SELECT * EXCEPT (wkt), st_geomfromwkt(wkt, 4326) AS geom
FROM read_files('/Volumes/workspace/ri_flooding/raw/warwick_buildings_rigis.parquet', format => 'parquet');

-- Load check: expect 38,602 buildings and 0 invalid. prep_data.py repairs the few
-- RIGIS outlines that cross themselves, because h3_coverash3 in Part 2 fails on them.
-- If invalid shows 1,015, the volume still has the old file: upload the new one.
SELECT count(*) AS buildings, count_if(NOT st_isvalid(geom)) AS invalid
FROM workspace.ri_flooding.buildings_rigis;

-- Part 2. Index both sources with H3 (resolution 11, cells about 2,000 m2)
-- Two footprints that overlap always share at least one covering cell, so joining on
-- the cell first and testing geometry second gives the exact answer without comparing
-- every building to every other building.
CREATE OR REPLACE TABLE workspace.ri_flooding.footprint_cells AS
SELECT 'microsoft' AS source, bldg_id, geom, explode(h3_coverash3(st_aswkt(geom), 11)) AS h3
FROM workspace.ri_flooding.buildings
UNION ALL
SELECT 'rigis_2022' AS source, bldg_id, geom, explode(h3_coverash3(st_aswkt(geom), 11)) AS h3
FROM workspace.ri_flooding.buildings_rigis;

-- Part 3. Pairs of footprints that overlap
CREATE OR REPLACE TABLE workspace.ri_flooding.footprint_pairs AS
SELECT DISTINCT m.bldg_id AS ms_id, r.bldg_id AS rigis_id
FROM workspace.ri_flooding.footprint_cells m
JOIN workspace.ri_flooding.footprint_cells r
  ON m.h3 = r.h3 AND m.source = 'microsoft' AND r.source = 'rigis_2022'
WHERE st_intersects(m.geom, r.geom);

-- Part 4. Flag each footprint as found in both sources or in one only
CREATE OR REPLACE TABLE workspace.ri_flooding.footprint_match AS
SELECT 'microsoft' AS source, b.bldg_id, b.geom, p.ms_id IS NOT NULL AS matched
FROM workspace.ri_flooding.buildings b
LEFT JOIN (SELECT DISTINCT ms_id FROM workspace.ri_flooding.footprint_pairs) p ON p.ms_id = b.bldg_id
UNION ALL
SELECT 'rigis_2022' AS source, b.bldg_id, b.geom, p.rigis_id IS NOT NULL AS matched
FROM workspace.ri_flooding.buildings_rigis b
LEFT JOIN (SELECT DISTINCT rigis_id FROM workspace.ri_flooding.footprint_pairs) p ON p.rigis_id = b.bldg_id;

-- Part 5. The comparison: totals, SFHA counts and typical size, by source and match status
CREATE OR REPLACE TABLE workspace.ri_flooding.footprint_sfha AS
SELECT DISTINCT m.source, m.bldg_id
FROM workspace.ri_flooding.footprint_match m
JOIN workspace.ri_flooding.flood f
  ON f.SFHA_TF = 'T' AND st_intersects(m.geom, f.geom);

SELECT m.source,
       CASE WHEN m.matched THEN 'in both' ELSE 'this source only' END AS status,
       count(*) AS buildings,
       count(s.bldg_id) AS in_sfha,
       round(median(st_area(st_transform(m.geom, 26919)))) AS median_area_m2
FROM workspace.ri_flooding.footprint_match m
LEFT JOIN workspace.ri_flooding.footprint_sfha s USING (source, bldg_id)
GROUP BY ALL
ORDER BY source, status;

-- Part 6. Spot-check: a random sample of the footprints in the SFHA that only RIGIS has.
-- Paste lat, lon into Google Maps. Expect a mix of real sheds and garages, buildings that
-- are missing from Microsoft's data, and lidar false positives such as boats in boatyards.
-- Sorting by a hash of the ID shuffles the rows but gives the same 25 every time.
SELECT m.bldg_id,
       round(st_area(st_transform(m.geom, 26919))) AS area_m2,
       round(st_y(st_centroid(m.geom)), 6) AS lat,
       round(st_x(st_centroid(m.geom)), 6) AS lon
FROM workspace.ri_flooding.footprint_match m
JOIN workspace.ri_flooding.footprint_sfha s USING (source, bldg_id)
WHERE m.source = 'rigis_2022' AND NOT m.matched
ORDER BY xxhash64(m.bldg_id)
LIMIT 25;
