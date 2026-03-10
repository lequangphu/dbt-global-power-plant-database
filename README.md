# dbt Global Power Plant Database

A dbt project for analyzing the [Global Power Plant Database](https://datasets.wri.org/dataset/globalpowerplantdatabase) from the World Resources Institute.

## About the Data

The Global Power Plant Database is a comprehensive, open source database of power plants around the world. It covers approximately 35,000 power plants from 167 countries and includes thermal plants (e.g., coal, gas, oil, nuclear, biomass, waste, geothermal) and renewables (e.g., hydro, wind, solar). Each power plant is geolocated and entries contain information around plant capacity, generation, ownership, and fuel type.

## Project Structure

```
├── models/
│   ├── staging/       # Staging models with light cleaning
│   ├── intermediate/  # Business logic transformations
│   └── marts/         # Final aggregated models
├── seeds/             # CSV seed files
├── tests/             # Data tests
├── analyses/          # Exploratory SQL queries
├── macros/            # Reusable SQL macros
└── snapshots/         # Slowly changing dimension snapshots
```

## Setup

### 1. Install dependencies

```bash
uv sync
```

### 2. Configure your database

Create a local profiles file:
```bash
cp profiles/profiles.yml profiles/profiles.yml.local
# Edit profiles/profiles.yml.local with your database credentials
```

### 3. Run dbt

```bash
# Set the profiles directory
export DBT_PROFILES_DIR=$(pwd)/profiles

# Seed the database with the CSV data
uv run dbt seed

# Run models
uv run dbt run

# Run tests
uv run dbt test
```

## Development

```bash
# Compile models without running
uv run dbt compile

# Generate documentation
uv run dbt docs generate

# View the lineage (requires docs generate)
uv run dbt docs serve
```

## Data Dictionary

### Key Columns
- `power_plant_id`: Unique identifier (GPPD IDNR)
- `power_plant_name`: Name of the power plant
- `country_code`: 3-letter ISO country code
- `capacity_mw`: Electrical generating capacity in megawatts
- `primary_fuel`: Primary fuel type (Hydro, Solar, Wind, Coal, Gas, Oil, Nuclear, etc.)
- `commissioning_year`: Year the plant was commissioned
- `latitude`/`longitude`: Geographic coordinates

## Stage 1 Complete

This stage includes:
- ✅ Improved staging model with data quality scoring
- ✅ Fuel classification macro
- ✅ Intermediate model with enriched attributes
- ✅ Comprehensive test suite (15+ tests)
- ✅ Full documentation

## Stage 2 Complete

This stage includes:
- ✅ Unpivoted generation data (wide → tall: ~29k plants → ~170k plant-year records)
- ✅ CO2 emissions calculation macro
- ✅ Annual plant metrics with window functions (YoY analysis)
- ✅ Country-level aggregates mart
- ✅ Business logic tests (36+ total tests)
- ✅ Full documentation

**Key Metrics:**
- ~170,000 plant-year records from unpivoting wide-format generation columns
- Window functions for time-series analysis (LAG, ROW_NUMBER)
- Carbon emissions calculated across all records
- Country-level renewable share and carbon intensity metrics

## Stage 3 Complete

This stage includes:
- ✅ Dimensional model with surrogate keys (Kimball methodology)
- ✅ Annual generation fact table with foreign keys
- ✅ Incremental capacity snapshot model
- ✅ Type 2 SCD for tracking plant attribute changes
- ✅ Comprehensive test suite (48+ tests)
- ✅ Full dbt documentation with lineage

**Key Achievements:**
- Proper star schema with fact/dimension tables
- Surrogate keys for efficient joins (MD5 hash)
- Incremental materialization for performance (delete+insert strategy)
- Type 2 slowly changing dimensions via dbt snapshots
- Production-grade test coverage

## Project Complete

All three stages complete:
- ✅ Stage 1: Foundation (data quality, business logic, testing)
- ✅ Stage 2: Core Analytics (unpivoting, window functions, marts)
- ✅ Stage 3: Production Features (dimensional modeling, incremental, SCD)

**Final Stats:**
- 10 models across staging/intermediate/mart layers
- 6 reusable macros
- 48+ tests covering data quality and business logic
- Full dimensional model following Kimball methodology
- Incremental and snapshot models for production efficiency

## License

The data is sourced from the Global Power Plant Database by World Resources Institute, available under the [CC-BY-4.0 license](https://creativecommons.org/licenses/by/4.0/).
