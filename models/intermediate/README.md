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

## Future Models (Stages 2-4)

- `int_generation_unpivoted` - Wide to tall transformation
- `int_annual_plant_metrics` - Capacity utilization, emissions
- `int_country_metrics` - Country-level aggregates
