# Mart Models

Consumption-ready models for BI tools and analysis.

## Dimensional Model (Stage 3)

This project follows **Kimball dimensional modeling methodology** with a star schema:

### Dimension Tables

#### `dim_plants.sql`

**Purpose:** Power plant dimension with surrogate keys

**Grain:** One row per power plant

**Key Features:**
- **Surrogate key:** `plant_key` (MD5 hash of power_plant_id)
- **Natural key:** `power_plant_id` (source system identifier)
- **Type 2 SCD:** Historical changes tracked via `snap_plants_history`

**Columns:**
- `plant_key` - Surrogate key for fact table joins
- `power_plant_id` - Natural key
- `power_plant_name`, `country_code`, `country_name`
- `latitude`, `longitude`, `capacity_mw`
- `primary_fuel`, `fuel_category`, `commissioning_year`
- `valid_from`, `valid_to` - SCD Type 2 date fields

### Fact Tables

#### `fct_generation_annual.sql`

**Purpose:** Annual power plant generation metrics

**Grain:** One row per plant per year

**Foreign Keys:**
- `plant_key` → `dim_plants.plant_key`
- `date_key` → Time dimension (year as date)

**Measures (Facts):**
- `generation_gwh` - Electricity generated
- `capacity_mw` - Nameplate capacity
- `capacity_utilization_pct` - Efficiency metric
- `co2_emissions_tonnes` - Carbon emissions
- `generation_yoy_growth_pct` - Year-over-year change

**Degenerate Dimensions:** `report_year`, `primary_fuel`, `fuel_category`

**Questions this answers:**
- What was total generation by country/year?
- Which plants have highest capacity utilization?
- How do emissions vary by fuel type over time?
- What are the YoY growth trends?

#### `fct_capacity_snapshot.sql`

**Purpose:** Incremental snapshot of latest plant capacity

**Materialization:** Incremental (delete+insert strategy for Postgres)

**Grain:** One row per plant (latest state)

**Use Case:** Track current capacity without reprocessing all historical data

## Models

### `mart_country_fuel_summary.sql`

**Purpose:** Primary country-level analytics mart

**Metrics per country-year:**
- Total capacity and generation
- Renewable capacity and generation
- Renewable share (%)
- Carbon intensity (tCO2/GWh)
- Number of fuel types

**Questions this answers:**
- Which countries have the most renewable capacity?
- How is each country transitioning to clean energy?
- What is the carbon intensity of each country's grid?
- Which fuel types dominate in each country?

**Sample query: Top renewable countries in 2019**
```sql
select
    country_name,
    renewable_capacity_pct,
    carbon_intensity_tco2_per_gwh
from {{ ref('mart_country_fuel_summary') }}
where report_year = 2019
order by renewable_capacity_pct desc
limit 10
```

**Output columns:**
- `country_code` - 3-letter ISO country code
- `country_name` - Full country name
- `report_year` - Year of metrics
- `country_total_capacity_mw` - Total electrical capacity
- `country_total_generation_gwh` - Total electricity generation
- `renewable_capacity_mw` - Total renewable capacity
- `renewable_capacity_pct` - Renewable capacity as % of total
- `renewable_generation_pct` - Renewable generation as % of total
- `carbon_intensity_tco2_per_gwh` - CO2 per GWh generated
- `fuel_types_count` - Number of different fuel types

### `power_plant_summary.sql`

**Purpose:** Plant-level summary for individual plant analysis

**Summary per plant:**
- Total capacity and generation across all years
- Fuel category and primary fuel
- Location and commissioning year
- Data quality score
