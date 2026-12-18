-- Step 1: Workspace setup
-- Run in the SQL Editor with your SQL warehouse selected.
-- If your catalog isn't named "workspace" (check Catalog in the sidebar), replace it in every sql/ file.

CREATE SCHEMA IF NOT EXISTS workspace.ri_flooding;
CREATE VOLUME IF NOT EXISTS workspace.ri_flooding.raw;

-- Next: upload the four .parquet files in data/out (skip .gitkeep)
-- New > Add or upload data > Upload files to a volume > workspace.ri_flooding.raw
