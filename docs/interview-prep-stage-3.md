# Stage 3 Interview Preparation

## Technical Talking Points

### Dimensional Modeling

"I built a proper dimensional model following Kimball methodology:
- **dim_plants**: Dimension table with surrogate keys (MD5 hash of power_plant_id)
- **fct_generation_annual**: Fact table with foreign keys to dimensions
- **Grain**: One row per plant per year in the fact table
- Surrogate keys use MD5 hash of natural keys for stability"

### Incremental Loading

"I implemented incremental materialization for the capacity snapshot:
- Only processes changed records on subsequent runs
- Uses unique_key for deduplication
- Delete+insert strategy for Postgres (insert_overwrite is BigQuery-only)
- Significantly faster than full refresh for large datasets"

### Type 2 Slowly Changing Dimensions

"Created a snapshot table to track historical changes:
- Records when plant attributes change (capacity, fuel, owner)
- Uses timestamp strategy for change detection
- Enables analysis of plant evolution over time
- dbt handles the valid_from/valid_to logic automatically"

### Testing Strategy

"I built a comprehensive test suite with 48+ tests:
- Custom test macros for fact table validation (unique_plant_year, measure_non_negative)
- Dimension table tests (surrogate_key_valid, scd_dates_valid)
- Relationship tests to ensure referential integrity
- Business logic tests for data quality"

## Sample Interview Questions

**Q: How do you handle slowly changing dimensions?**

A: "I use dbt snapshots with Type 2 strategy. The snapshot table captures
   changes to plant attributes over time, with valid_from/valid_to dates.
   This lets us analyze historical trends even when source data changes.
   I configured it with the timestamp strategy so dbt automatically detects
   when attributes change and creates new records."

**Q: Why use surrogate keys?**

A: "Surrogate keys provide stability - if the natural key changes, our
   joins still work. They're also smaller/faster for joins. I use MD5
   hash of the natural key so it's deterministic and stable across runs.
   This is a standard pattern in dimensional modeling following Kimball."

**Q: How do you optimize for performance?**

A: "I use incremental materialization for large tables that update frequently.
   The capacity snapshot only processes changed records, not the full dataset.
   For the initial load, I use table materialization, then switch to incremental.
   I also use delete+insert strategy for Postgres since insert_overwrite
   is BigQuery-specific."

**Q: What's the grain of your fact table?**

A: "The fact table has a grain of one row per plant per year. This means
   each combination of plant_key and report_year is unique in the table.
   The fact table contains foreign keys to the dimension table and numeric
   measures like generation_gwh, capacity_mw, and capacity_utilization_pct."

**Q: How do you ensure data quality?**

A: "I have a comprehensive test suite with 48+ tests including:
   - Not null tests on critical fields
   - Unique tests on surrogate keys
   - Relationship tests to ensure referential integrity
   - Business logic tests for reasonable values (renewable share 0-100%)
   - SCD date validation tests"

## Architecture Decisions

**Why Kimball?**

- Industry standard for analytics engineering
- Clear separation of facts (measures) and dimensions (attributes)
- Optimized for BI tool queries
- Scalable to complex domains

**Why incremental over snapshot?**

- Snapshot captures all history; incremental captures latest state
- Use snapshot for SCD, incremental for performance
- Both serve different purposes in a production pipeline

**Why MD5 hash for surrogate keys?**

- Deterministic - same input always produces same output
- Fixed length - good for join performance
- No collisions for practical purposes
- Industry-standard approach

## Portfolio Talking Points

**Technical Skills:**
- "Built a proper dimensional model following Kimball methodology with surrogate keys"
- "Implemented incremental loading for efficient data pipeline updates"
- "Created Type 2 slowly changing dimensions to track historical attribute changes"
- "Designed comprehensive test suite with 48+ tests covering data quality and business logic"

**Production Readiness:**
- "Used incremental materialization to optimize performance on subsequent runs"
- "Implemented snapshot-based SCD to track data evolution over time"
- "Created fact table with proper foreign key relationships"
- "Fully documented data pipeline with dbt docs and lineage"

**Architecture:**
- "Followed industry-standard dimensional modeling patterns"
- "Separation of concerns: staging → intermediate → mart layers"
- "Proper grain definition for fact tables (one row per plant-year)"
- "Reusable macros for common calculations"

## Key Metrics to Share

- **10 models** across staging/intermediate/mart layers
- **6 reusable macros** for common calculations
- **48+ tests** covering data quality and business logic
- **34,936 records** in capacity snapshot
- **~170,000 plant-year records** in annual generation fact table
- **Full dimensional model** with proper star schema
- **Type 2 SCD** via dbt snapshots
- **Incremental materialization** for performance
