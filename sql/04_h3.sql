-- Step 4: H3 aggregation
-- Roll building results up to H3 hexagons at resolution 9 (about 0.1 km2 each).

-- Part 1. Exposure per hexagon
CREATE OR REPLACE TABLE workspace.ri_flooding.h3_exposure AS
SELECT h3_longlatash3(st_x(c), st_y(c), 9) AS h3,
       count(*) AS buildings,
       sum(in_sfha) AS sfha_buildings,
       round(100 * sum(in_sfha) / count(*), 1) AS pct_sfha
FROM (
  SELECT st_centroid(b.geom) AS c,
         CASE WHEN s.bldg_id IS NULL THEN 0 ELSE 1 END AS in_sfha
  FROM workspace.ri_flooding.buildings b
  LEFT JOIN workspace.ri_flooding.bldg_in_sfha s USING (bldg_id)
)
GROUP BY 1;

-- Part 2. Hot spots
SELECT h3, buildings, sfha_buildings, pct_sfha
FROM workspace.ri_flooding.h3_exposure
WHERE buildings >= 10
ORDER BY sfha_buildings DESC
LIMIT 20;

-- Part 3. H3-indexed join. Cover the SFHA polygons with cells, join on cell ID,
-- then run the exact test only on matches. Should equal the Step 3, Part 3 count.
WITH fc AS (
  SELECT f.geom, explode(h3_coverash3(st_aswkt(f.geom), 9)) AS h3
  FROM workspace.ri_flooding.flood f
  WHERE f.SFHA_TF = 'T'
),
bc AS (
  SELECT bldg_id, st_centroid(geom) AS c,
         h3_longlatash3(st_x(st_centroid(geom)), st_y(st_centroid(geom)), 9) AS h3
  FROM workspace.ri_flooding.buildings
)
SELECT count(DISTINCT bc.bldg_id) AS centroid_in_sfha
FROM bc
JOIN fc ON bc.h3 = fc.h3 AND st_contains(fc.geom, bc.c);
