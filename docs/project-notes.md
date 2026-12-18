# Project notes: open questions

The map shows which buildings in Warwick are in FEMA's floodplain today: 1,611 of 32,949. These notes cover what that leaves unanswered, starting with cost and sea level rise.

## What this doesn't tell us yet

- **How deep the water gets.** A building with an inch of water in the yard counts the same as one with four feet in the living room.
- **What it would cost.** The map counts buildings, not dollars.
- **Who is affected.** It doesn't show who lives there, or whether they have flood insurance.
- **What happens later.** FEMA's map doesn't include future sea level rise.
- **Flooding outside the line.** Heavy rain can flood streets and basements that FEMA doesn't map.

## Cost: what would a 100-year storm do?

The estimate for each building is **value × percent damaged**, and the percent depends on how deep the water is above the first floor. If a damage curve says 20% at a certain depth, a $300,000 building loses $60,000. (Those numbers are only an example.)

| What it takes | Where it could come from |
| --- | --- |
| Building value | Warwick's property records, or the National Structure Inventory |
| Flood height | FEMA's flood elevations. 1,427 of the 1,611 buildings touch a zone that has one. |
| Ground height | National Structure Inventory, or state lidar |
| First-floor height | National Structure Inventory (a typical height for each foundation type, not a measurement), or FEMA elevation certificates the city has on file |
| Percent damaged at each depth | Damage curves from FEMA's Hazus model |

### Which building value?

**[Warwick's property records](https://gis.vgsi.com/warwickri/)** list land and building values for each parcel. The city says they reflect 100% of fair market value as of December 31, 2024. They trail today's market because prices have moved since, not because they're set low on purpose.

- Only the building value matters here, because the land survives a flood.
- Market value isn't repair cost. Damage estimates need the cost to rebuild.
- The site looks up one property at a time. Covering the whole city means asking the assessor for a data export and a parcel map.

**The [National Structure Inventory](https://www.hec.usace.army.mil/confluence/nsi)** from the US Army Corps of Engineers is a free download. It has an estimated value, foundation type and first-floor height for each structure. The values are modeled from building type, size and age, and the heights are typical ones for each foundation type. The Corps describes it as a [modeled inventory, not a building-by-building check](https://www.hec.usace.army.mil/confluence/nsi/technicalreferences/latest/technical-documentation), so it's better for totals than for any single house.

The best plan is to start with the inventory, then check its totals against the city's records.

### First look

The inventory has 1,328 Warwick structures in the floodplain, close to this project's center-point count of 1,335. It estimates:

| | In the floodplain |
| --- | --- |
| Value of the structures | $507 million |
| Cost to replace them new | $721 million |
| Contents | $411 million |

**This is what's exposed, not the expected damage.** Most buildings wouldn't be a total loss. The damage estimate needs the depth step above.

## Sea level rise: how would the numbers change?

The same steps can be run again with higher water, for example 1, 3, 5 and 7 feet.

- **More buildings flood,** because the floodplain spreads inland.
- **The same buildings flood deeper,** so each one costs more.
- **The increase probably won't be steady.** Costs can jump once water reaches a low, flat neighborhood. Finding those jumps may be the most useful result.
- **Big floods come more often.** Today's 100-year flood has about a 26% chance of happening at least once in 30 years. Higher seas raise that.

**Data:** [STORMTOOLS](https://stormtools-mainpage-crc-uri.hub.arcgis.com/), from the University of Rhode Island, maps coastal storm flooding with and without sea level rise. RIGIS has a version for the state's whole coast, [the 100-year storm plus 0, 1, 3, 5 and 7 feet of sea level rise](https://www.rigis.org/datasets/f5c6e89646c54c8a8d6922b58a199832), and it covers Warwick.

STORMTOOLS isn't FEMA's map with more water added. It uses a cautious (upper 95% confidence) estimate of the storm surge, so it floods more land even with no sea level rise. It also leaves out river flooding, such as the Pawtuxet. The fair comparison is STORMTOOLS today against STORMTOOLS with higher seas, not FEMA today against STORMTOOLS later.

## More questions

**Now** means the data is already loaded. **Next** means free data exists. **Hard** means it needs restricted data or new modeling.

| Question | What it needs | When |
| --- | --- | --- |
| **Buildings** | | |
| How many buildings are in the 0.2% (500-year) zone, just past the line? | Flood zones already loaded | Now |
| How many are in the coastal wave zone (VE), where damage is worst? | Flood zones already loaded | Now |
| Does the count change with newer building data? | RIGIS 2022 footprints | Done ([results](../README.md#does-the-building-data-change-the-answer)) |
| How many were built before Warwick had flood maps? | Year built, date of the first map | Next |
| Are people still building in the floodplain? | Year built, building permits | Next |
| **Money** | | |
| What would a typical year of flooding cost, averaged over time? | Flood depths for several storm sizes | Next |
| How much of the city's property tax base is in the floodplain? | Assessor export | Next |
| Which neighborhoods would save the most from raising homes? | Damage estimates, cost to raise a home | Hard |
| Does being in the floodplain lower sale prices? | Sales records | Hard |
| **People** | | |
| How many residents are in the floodplain, and how many are over 65? | National Structure Inventory, Census | Next |
| Are lower-income neighborhoods more exposed? | Census income data | Next |
| How many buildings have flood insurance? | [FEMA policy data](https://www.fema.gov/openfema-data-page/nfip-redacted-policies-v3), by area, not address | Next |
| **City services** | | |
| Which neighborhoods would be cut off when roads flood? | Road network, flood depths | Next |
| Are fire stations, schools or the sewer plant exposed? | RIGIS facility locations | Next |
| **Checking the map** | | |
| Do past insurance claims match FEMA's map? | [FEMA claims data](https://www.fema.gov/openfema-data-page/nfip-redacted-claims-v3) | Next |
| Does the map capture river flooding like the Pawtuxet in March 2010? | High-water marks, claims | Next |
| Where does heavy rain flood streets outside the floodplain? | Drainage model, city flood reports | Hard |

## Suggested order

1. Answer the two remaining "Now" questions.
2. Estimate 100-year damage with the National Structure Inventory, and check its values against the city's.
3. Repeat it with 1, 3, 5 and 7 feet of sea level rise.
4. Add people and insurance: who is exposed, and who isn't covered.

Dollar estimates should be published by neighborhood, not by house. They aren't accurate enough for a single home, and they could affect its owner.
