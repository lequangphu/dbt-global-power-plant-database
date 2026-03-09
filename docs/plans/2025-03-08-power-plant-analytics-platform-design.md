# Power Plant Analytics Platform - Design Document

**Date**: 2025-03-08
**Author**: Design created through brainstorming session
**Status**: Approved

## Overview

Build a comprehensive analytics platform on the Global Power Plant Database that demonstrates advanced SQL, dbt features, and analytics engineering best practices. The platform transforms raw power plant data into a dimensional model suitable for BI tools and analysis.

**Goals:**
- Showcase SQL/dbt technical skills for hiring managers
- Demonstrate production-grade data engineering practices
- Build incrementally with portfolio-ready deliverables at each stage

## Architecture

### Data Model (Dimensional)

```
Source Layer (seed)
    ↓
Staging Layer (clean, type, rename)
    ↓
Intermediate Layer (business logic)
    ↓
Mart Layer (facts & dimensions)
```

### Layer Responsibilities

| Layer | Purpose | Materialization |
|-------|---------|----------------|
| Staging | Clean, type, rename from source | View |
| Intermediate | Business logic, calculations | Table |
| Mart | Consumable models (facts/dimensions) | Table/Incremental |

## Component Breakdown

### Models (14 total)

**Staging (1 model)**
- `stg_global_power_plants.sql` - Data type casting, null handling, quality flags

**Intermediate (5 models)**
- `int_plants_enriched.sql` - Plant age, fuel categories, quality flags
- `int_fuel_emission_factors.sql` - Carbon intensity lookup table (macro)
- `int_generation_unpivoted.sql` - Wide → tall transform (2013-2019 columns → rows)
- `int_annual_plant_metrics.sql` - Capacity utilization, generation trends
- `int_country_metrics.sql` - Country-level aggregates, renewable share

**Marts (4 models)**
- `dim_plants.sql` - Dimension table (surrogate key, attributes)
- `fct_generation_annual.sql` - Fact table (plant_id, year, generation, emissions)
- `fct_capacity_snapshot.sql` - Incremental fact (latest capacity per plant)
- `mart_country_fuel_summary.sql` - Consumable aggregates for BI

### Macros (4 macros)

- `get_fuel_category()` - Classify fuel as renewable/fossil/other
- `calculate_co2_emissions()` - CO2 = generation × emission_factor
- `calculate_capacity_utilization()` - generation / (capacity × 8760)
- `get_data_quality_score()` - Returns completeness % for key fields

### Tests (20+ tests)

**Data quality tests (on staging)**
- Commissioning year between 1900-current year
- Latitude/longitude within valid ranges
- Capacity > 0
- Primary fuel in allowed values

**Business logic tests (on intermediate/marts)**
- Fuel category matches classification rules
- Emissions >= 0
- Capacity utilization between 0-100%
- No duplicate plant/year combinations in fact table

**Custom tests (in tests/ directory)**
- `test_generation_trend_plausible()` - Year-over-year change < 500%
- `test_renewable_share_valid()` - Sum of renewables <= total capacity

## Data Flow

```
1. RAW DATA (seed)
   - 29,000 rows, wide format (2013-2019 columns)
   - String types, nulls, inconsistent values
   ↓
2. STAGING: stg_global_power_plants
   - Cast: capacity_mw → NUMERIC, commissioning_year → INTEGER
   - Clean: Trim whitespace, standardize country codes
   - Flag: Create quality_score column
   - Output: 29,000 rows, typed columns
   ↓
3. INTERMEDIATE: int_generation_unpivoted
   - Unpivot: generation_gwh_2013, 2014... → rows
   - Structure: plant_id | year | generation_gwh | is_estimated
   - Output: ~170,000 rows (29k plants × ~6 years)
   ↓
4. INTERMEDIATE: int_annual_plant_metrics
   - Join: plants + unpivoted generation
   - Calculate: capacity_utilization, co2_emissions, yoy_change
   - Output: ~170,000 rows with metrics
   ↓
5. MARTS: fct_generation_annual + dim_plants
   - Fact table: plant_id, year, generation, emissions, utilization
   - Dimension: surrogate key, all plant attributes (Type 2 SCD)
   ↓
6. MART: mart_country_fuel_summary
   - Aggregate: BY country, fuel, year
   - Output: ~5,000 rows for BI consumption
```

## Key SQL Patterns Demonstrated

| Pattern | Where Used | Complexity |
|---------|-----------|------------|
| Unpivoting | int_generation_unpivoted | Advanced |
| Window functions | int_annual_plant_metrics, marts | Advanced |
| Surrogate keys | dim_plants | Intermediate |
| Type 2 SCD | dim_plants (snapshot) | Advanced |
| Incremental load | fct_capacity_snapshot | Advanced |
| CTE chains | All intermediate/marts | Intermediate |
| CASE statements | int_plants_enriched, macros | Intermediate |

## Incremental Build Stages

### Stage 1: Foundation (~1 week)
- Improved staging model with data quality flags
- First intermediate model (int_plants_enriched)
- First macro (get_fuel_category)
- Basic test suite (10+ tests)
- Documentation

**Portfolio talking points:**
- "Built staging layer with data quality scoring"
- "Created reusable macro for fuel classification"

### Stage 2: Core Analytics (~1.5 weeks)
- Unpivoted generation model
- Annual plant metrics with window functions
- CO2 emissions macro
- First mart model
- Business logic tests

**Portfolio talking points:**
- "Unpivoted wide data to create proper fact table"
- "Used window functions for YoY calculations"
- "Built carbon emissions with reusable macro"

### Stage 3: Production Features (~1.5 weeks)
- Dimensional model with surrogate keys
- Incremental snapshot model
- Type 2 SCD
- Comprehensive test suite (20+ tests)
- dbt docs

**Portfolio talking points:**
- "Built Kimball dimensional model"
- "Implemented incremental loading"
- "Created Type 2 SCD for tracking changes"

### Stage 4: Polish (~0.5 weeks)
- dbt docs fully populated
- DAG visualization
- README updates
- Optional analysis findings

## Success Criteria

- [ ] All models compile without errors
- [ ] All tests pass
- [ ] dbt docs generate successfully
- [ ] Data flow is documented
- [ ] Each stage produces something interview-worthy

## Next Steps

1. Implement Stage 1 (Foundation)
2. Verify and test Stage 1 deliverables
3. Proceed to Stage 2 upon approval
4. Continue through all stages

## References

- Global Power Plant Database: https://datasets.wri.org/dataset/globalpowerplantdatabase
- dbt Documentation: https://docs.getdbt.com/
- Kimball Dimensional Modeling: https://www.kimballgroup.com/
