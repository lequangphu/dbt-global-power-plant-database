# Models Directory Structure

This dbt project follows a layered architecture pattern:

```
models/
├── staging/     # Raw data with light cleaning and type casting
├── intermediate/ # Business logic and transformations
└── marts/       # Final aggregated models for consumption
```

## Staging Layer (`models/staging/`)
- `stg_global_power_plants.sql`: Raw power plant data with renamed columns and light transformations

## Intermediate Layer (`models/intermediate/`)
- (Coming soon) Business logic transformations

## Marts Layer (`models/marts/`)
- `power_plant_summary.sql`: Aggregated statistics by country and fuel type

## Seeds
- `global_power_plant_database.csv`: Raw data from WRI Global Power Plant Database v1.3.0
