# Mart Models

Consumption-ready models for BI tools and analysis.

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
