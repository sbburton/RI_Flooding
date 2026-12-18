-- Step 6: Map layers
-- Builds the four layers the web map shows. Run after 04_h3.sql, then run the
-- Step 6 cell in notebooks/python_cells.py to export them.

-- Part 1. Hexagons at four sizes
-- Zoomed out, the map shows resolution 8; zoomed in to a street, resolution 11.
-- Each size is counted from the building points, not added up from smaller hexagons,
-- because H3 hexagons don't fit exactly inside the next size up.
CREATE OR REPLACE TABLE workspace.ri_flooding.h3_exposure_multi AS
WITH pts AS (
  SELECT st_x(st_centroid(b.geom)) AS lon,
         st_y(st_centroid(b.geom)) AS lat,
         CASE WHEN s.bldg_id IS NULL THEN 0 ELSE 1 END AS in_sfha
  FROM workspace.ri_flooding.buildings b
  LEFT JOIN workspace.ri_flooding.bldg_in_sfha s USING (bldg_id)
),
cells AS (
  SELECT 8 AS res, h3_longlatash3string(lon, lat, 8) AS h3, in_sfha FROM pts
  UNION ALL
  SELECT 9, h3_longlatash3string(lon, lat, 9), in_sfha FROM pts
  UNION ALL
  SELECT 10, h3_longlatash3string(lon, lat, 10), in_sfha FROM pts
  UNION ALL
  SELECT 11, h3_longlatash3string(lon, lat, 11), in_sfha FROM pts
)
SELECT res, h3, count(*) AS buildings, sum(in_sfha) AS sfha_buildings
FROM cells
GROUP BY ALL;

-- Part 2. Every building, flagged in or out of the SFHA, with the share of its footprint inside
CREATE OR REPLACE TABLE workspace.ri_flooding.map_buildings AS
WITH overlap AS (
  SELECT b.bldg_id,
         sum(st_area(st_intersection(b.geom, f.geom))) / any_value(st_area(b.geom)) AS share
  FROM workspace.ri_flooding.buildings b
  JOIN workspace.ri_flooding.flood f
    ON f.SFHA_TF = 'T' AND st_intersects(b.geom, f.geom)
  GROUP BY b.bldg_id
)
SELECT b.bldg_id,
       CASE WHEN o.bldg_id IS NULL THEN 0 ELSE 1 END AS in_sfha,
       CAST(round(100 * coalesce(o.share, 0)) AS INT) AS pct_inside,
       st_asgeojson(b.geom) AS geojson
FROM workspace.ri_flooding.buildings b
LEFT JOIN overlap o USING (bldg_id);

-- Part 3. The flood zone itself
CREATE OR REPLACE TABLE workspace.ri_flooding.map_sfha AS
SELECT FLD_ZONE AS zone, st_asgeojson(geom) AS geojson
FROM workspace.ri_flooding.flood
WHERE SFHA_TF = 'T';

-- Part 4. The city boundary
CREATE OR REPLACE TABLE workspace.ri_flooding.map_boundary AS
SELECT st_asgeojson(geom) AS geojson
FROM workspace.ri_flooding.boundary;

-- Part 5. Check: every row should say 32,949 buildings and 1,611 in the SFHA
SELECT concat('hexagons, resolution ', res) AS layer, count(*) AS shapes,
       sum(buildings) AS buildings, sum(sfha_buildings) AS in_sfha
FROM workspace.ri_flooding.h3_exposure_multi
GROUP BY res
UNION ALL
SELECT 'buildings', count(*), count(*), sum(in_sfha)
FROM workspace.ri_flooding.map_buildings
ORDER BY shapes;
