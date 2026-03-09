# Intermediate Models

Intermediate models apply business logic and transformations to staging data. They prepare data for the final mart layer.

## Models

### `int_plants_enriched.sql`

Enriches power plant data with:
- **Fuel category**: Classification via macro (Renewable/Nuclear/Fossil/Other/Unknown)
- **Plant age**: Calculated from commissioning year
- **Quality flags**: Flags for estimated generation and valid capacity

**Columns added:**
- `fuel_category` - Fuel classification
- `plant_age_years` - Age of plant in years
- `has_estimated_generation` - Boolean flag
- `has_valid_capacity` - Boolean flag

### `int_generation_unpivoted.sql`

**Key transformation:** Unpivots wide format (2013-2019 columns) to tall format (one row per plant-year).

**Input:** ~29,000 plants × 7 years of columns
**Output:** ~170,000 plant-year records

This enables:
- Time-series analysis
- Proper fact table design
- Year-over-year calculations

**Columns:**
- `power_plant_id` - Plant identifier
- `report_year` - Year of generation data (2013-2019)
- `data_source_type` - 'reported' (actual) or 'estimated' (modelled)
- `generation_gwh` - Electricity generation in GWh

### `int_annual_plant_metrics.sql`

Calculates plant-level metrics with window functions:
- **Capacity utilization**: generation / (capacity × 8760 hours) × 100
- **CO2 emissions**: Via macro using fuel-specific emission factors
- **YoY growth**: Year-over-year percentage change using LAG()

**Window functions used:**
- `LAG(generation_gwh, 1) OVER (PARTITION BY power_plant_id ORDER BY report_year)` - Previous year's generation
- `LAG(capacity_utilization_pct, 1) OVER (PARTITION BY power_plant_id ORDER BY report_year)` - Previous year's utilization

### `int_country_metrics.sql`

Aggregates to country-fuel-year level with rankings:
- **Row number**: Ranks fuels by capacity within each country-year
- **Global renewable rank**: Ranks countries by renewable capacity

**Aggregates calculated:**
- `plant_count` - Number of power plants
- `total_capacity_mw` - Sum of capacity
- `total_generation_gwh` - Sum of generation
- `total_co2_emissions_tonnes` - Sum of CO2 emissions
- `avg_capacity_utilization_pct` - Average utilization
