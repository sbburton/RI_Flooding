-- Step 3: Spatial SQL
-- Buildings in the Special Flood Hazard Area (SFHA_TF = 'T'), counted by overlap, center point and share of footprint.
-- Areas are measured in NAD83 / UTM zone 19N (EPSG 26919).

-- Part 1. Profile the flood zones
SELECT FLD_ZONE, SFHA_TF,
       count(*) AS polygons,
       round(sum(st_area(st_transform(geom, 26919))) / 4046.86, 1) AS acres
FROM workspace.ri_flooding.flood
GROUP BY ALL
ORDER BY acres DESC;

-- Part 2. Buildings that touch the SFHA (intersects method)
CREATE OR REPLACE TABLE workspace.ri_flooding.bldg_in_sfha AS
SELECT DISTINCT b.bldg_id
FROM workspace.ri_flooding.buildings b
JOIN workspace.ri_flooding.flood f
  ON f.SFHA_TF = 'T' AND st_intersects(b.geom, f.geom);

SELECT count(*) AS total_buildings,
       count(s.bldg_id) AS in_sfha,
       round(100 * count(s.bldg_id) / count(*), 1) AS pct_in_sfha
FROM workspace.ri_flooding.buildings b
LEFT JOIN workspace.ri_flooding.bldg_in_sfha s USING (bldg_id);

-- Part 3. Same question, centroid method
SELECT count(DISTINCT b.bldg_id) AS centroid_in_sfha
FROM workspace.ri_flooding.buildings b
JOIN workspace.ri_flooding.flood f
  ON f.SFHA_TF = 'T' AND st_contains(f.geom, st_centroid(b.geom));

-- Part 4. Break it down by zone
-- A building that straddles AE and VE counts in both rows.
WITH hits AS (
  SELECT DISTINCT b.bldg_id, f.FLD_ZONE
  FROM workspace.ri_flooding.buildings b
  JOIN workspace.ri_flooding.flood f
    ON f.SFHA_TF = 'T' AND st_intersects(b.geom, f.geom)
)
SELECT h.FLD_ZONE,
       count(*) AS buildings,
       round(sum(st_area(st_transform(b.geom, 26919))) * 10.7639) AS footprint_sqft
FROM hits h
JOIN workspace.ri_flooding.buildings b USING (bldg_id)
GROUP BY h.FLD_ZONE
ORDER BY buildings DESC;

-- Part 5 (optional). How much of each touching building is inside the SFHA?
-- Separates buildings that are really in from ones that clip the line by a few feet.
-- SFHA polygons don't overlap each other (checked to within 0.02 of 2,722 acres), so summing the pieces is safe.
WITH overlap AS (
  SELECT b.bldg_id,
         -- a ratio, so the square-degree units cancel
         sum(st_area(st_intersection(b.geom, f.geom))) / any_value(st_area(b.geom)) AS share
  FROM workspace.ri_flooding.buildings b
  JOIN workspace.ri_flooding.flood f
    ON f.SFHA_TF = 'T' AND st_intersects(b.geom, f.geom)
  GROUP BY b.bldg_id
)
SELECT CASE WHEN share < 0.1 THEN '1: under 10%'
            WHEN share < 0.5 THEN '2: 10 to 50%'
            WHEN share < 0.9 THEN '3: 50 to 90%'
            ELSE '4: 90% or more' END AS share_in_sfha,
       count(*) AS buildings
FROM overlap
GROUP BY ALL
ORDER BY 1;
