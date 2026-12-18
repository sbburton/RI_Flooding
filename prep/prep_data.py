"""Clip FEMA flood zones, Microsoft building footprints and the town boundary
to Warwick, RI, and save each as Parquet with a WKT text column for upload to
a Databricks volume.

Run from the project folder:   python prep/prep_data.py
Reads:   data/raw  (download links are in the README; unzip everything there)
Writes:  data/out/warwick_flood.parquet
         data/out/warwick_buildings.parquet          (Microsoft)
         data/out/warwick_buildings_rigis.parquet    (RIGIS 2022, if downloaded)
         data/out/warwick_boundary.parquet

Files are found by name anywhere under data/raw, so the dated NFHL folder
name and nested unzip folders don't need editing. The town-name field is
detected automatically.
"""
from pathlib import Path
import sys

import geopandas as gpd
import pandas as pd

TOWN = "WARWICK"
ROOT = Path(__file__).resolve().parents[1]
RAW = ROOT / "data" / "raw"
OUT = ROOT / "data" / "out"

# Change a pattern here if your download is named differently.
TOWN_PATTERN = "*unicipal*"          # RIGIS municipal boundaries
NFHL_PATTERN = "NFHL_44*.gdb"        # FEMA NFHL for Rhode Island (state FIPS 44)
BLDG_PATTERN = "RhodeIsland.geojson" # Microsoft US Building Footprints
RIGIS_PATTERN = "FACILITY_Building_Footprints*"  # RIGIS 2022 footprints (optional)


def find(pattern, suffixes=None, required=True):
    """Newest file or folder under data/raw matching pattern."""
    hits = [p for p in RAW.rglob(pattern)
            if suffixes is None or p.suffix.lower() in suffixes]
    if not hits:
        if not required:
            return None
        sys.exit(f"Nothing under {RAW} matches '{pattern}'. "
                 "Check that the download is unzipped there, or change the pattern at the top of this script.")
    return max(hits, key=lambda p: p.stat().st_mtime)


def save(gdf, name, decimals=6):
    """Write a Parquet file with the geometry as WKT text.

    6 decimal places is about 10 cm, plenty for these shapes and a smaller file.
    decimals=-1 keeps full precision.
    """
    df = pd.DataFrame(gdf.drop(columns="geometry"))
    df["wkt"] = gdf.geometry.to_wkt(rounding_precision=decimals).values
    path = OUT / f"{name}.parquet"
    df.to_parquet(path, index=False)
    print(f"  {path.name}: {len(df):,} rows")


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    town_file = find(TOWN_PATTERN, {".shp", ".geojson", ".gpkg"})
    nfhl_gdb = find(NFHL_PATTERN)
    bldg_file = find(BLDG_PATTERN)
    rigis_file = find(RIGIS_PATTERN, {".geojson", ".gdb", ".shp", ".gpkg"}, required=False)
    print(f"Town boundaries: {town_file.relative_to(RAW)}")
    print(f"Flood zones:     {nfhl_gdb.relative_to(RAW)}")
    print(f"Buildings:       {bldg_file.relative_to(RAW)}")
    print(f"RIGIS buildings: {rigis_file.relative_to(RAW) if rigis_file else 'not found, skipping the comparison'}")

    towns = gpd.read_file(town_file).to_crs(4326)
    name_col = next((c for c in towns.columns if c != towns.geometry.name
                     and towns[c].astype(str).str.strip().str.upper().eq(TOWN).any()), None)
    if name_col is None:
        sys.exit(f"No column in {town_file.name} has the value {TOWN}. Columns: {list(towns.columns)}")
    town = towns[towns[name_col].astype(str).str.strip().str.upper() == TOWN][["geometry"]].dissolve()
    print(f"Town field:      {name_col}")

    print("Reading flood zones (a minute or two)...")
    flood = gpd.read_file(nfhl_gdb, layer="S_FLD_HAZ_AR", mask=town).to_crs(4326)
    flood = gpd.clip(flood, town, keep_geom_type=True)
    flood = flood[~flood.geometry.is_empty]
    flood = flood[["FLD_AR_ID", "FLD_ZONE", "ZONE_SUBTY", "SFHA_TF", "STATIC_BFE", "geometry"]]

    print("Reading buildings (a minute or two)...")
    bldg = gpd.read_file(bldg_file, mask=town).to_crs(4326)   # buildings touching Warwick
    bldg = bldg.reset_index(drop=True).reset_index(names="bldg_id")[["bldg_id", "geometry"]]

    if rigis_file:
        print("Reading RIGIS 2022 buildings (a minute or two)...")
        rigis = gpd.read_file(rigis_file, mask=town).to_crs(4326)
        id_col = next((c for c in ("bID", "OBJECTID") if c in rigis.columns), None)
        rigis = rigis.rename(columns={id_col: "rigis_bid"}) if id_col else rigis.assign(rigis_bid=None)
        rigis = rigis.reset_index(drop=True).reset_index(names="bldg_id")[["bldg_id", "rigis_bid", "geometry"]]
        # A few source outlines cross or touch themselves, and h3_coverash3 in
        # Databricks fails on invalid shapes. Repair only those; each keeps at
        # least 95% of its area.
        bad = ~rigis.is_valid
        rigis.loc[bad, "geometry"] = rigis.geometry[bad].make_valid(method="structure", keep_collapsed=False)
        print(f"  repaired {int(bad.sum())} invalid RIGIS outlines")

    print("Writing data/out:")
    save(flood, "warwick_flood")
    save(bldg, "warwick_buildings")
    if rigis_file:
        # RIGIS outlines follow the lidar in steps smaller than 10 cm, so rounding
        # them to 6 decimals breaks about 1,000 shapes. Keep full precision.
        save(rigis, "warwick_buildings_rigis", decimals=-1)
    save(town, "warwick_boundary")

    sfha = int((flood["SFHA_TF"] == "T").sum())
    print(f"\n{len(flood):,} flood polygons ({sfha:,} in the SFHA), {len(bldg):,} Microsoft buildings")
    if rigis_file:
        print(f"{len(rigis):,} RIGIS 2022 buildings")
    print("Step 2 checks these counts against Databricks.")


if __name__ == "__main__":
    main()
