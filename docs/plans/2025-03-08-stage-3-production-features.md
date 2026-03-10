# Stage 3: Production Features Implementation Plan

> **For Claude:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task.

**Goal:** Build production-grade dimensional models with surrogate keys, incremental loading for efficiency, Type 2 slowly changing dimensions for historical tracking, comprehensive test coverage, and complete documentation.

**Architecture:** Following Kimball dimensional methodology with proper fact/dimension structure, using surrogate keys for joins and incremental materialization for performance, implementing Type 2 SCD via dbt snapshots to track attribute changes over time.

**Tech Stack:** dbt (Postgres), SQL (joins, aggregations, window functions), dbt snapshots, incremental materialization

---

## Task 1: Add Capacity Utilization Macro

**Files:**
- Create: `macros/calculate_capacity_utilization.sql`
- Test: Verify with `dbt compile`

**Step 1: Create capacity utilization macro**

Create `macros/calculate_capacity_utilization.sql`:

```sql
{% macro calculate_capacity_utilization(generation_column, capacity_column) %}

    -- Capacity utilization % = (generation in MWh / (capacity in MW × 8760 hours)) × 100
    -- Assumes generation is in GWh, so multiply by 1000 to convert to MWh
    safe_divide(
        ({{ generation_column }} * 1000.0),
        ({{ capacity_column }} * 8760.0)
    ) * 100

{% endmacro %}

{% macro safe_divide(numerator, denominator) -%}
    case
        when {{ denominator }} = 0 or {{ denominator }} is null
        then null
        else {{ numerator }} / {{ denominator }}
    end
{%- endmacro %}
```

**Step 2: Add to macros/README.md**

Add to `macros/README.md`:

```markdown
## `calculate_capacity_utilization(generation_column, capacity_column)`

Calculates capacity utilization percentage.

**Parameters:**
- `generation_column` - Generation in GWh
- `capacity_column` - Capacity in MW

**Returns:** Capacity utilization percentage (0-100)

**Formula:** `(generation_gwh × 1000) / (capacity_mw × 8760) × 100`

**Example:**
```sql
{{ calculate_capacity_utilization('generation_gwh', 'capacity_mw') }}
```
```

**Step 3: Verify macro compiles**

Run: `DBT_PROFILES_DIR=$(pwd)/profiles uv run dbt compile --select macros`

Expected: Compiled successfully

**Step 4: Commit**

```bash
git add macros/
git commit -m "feat: add capacity utilization calculation macro"
```

---

## Task 2: Create Plant Dimension Table with Surrogate Key

**Files:**
- Create: `models/marts/dim_plants.sql`
- Modify: `models/marts/schema.yml`

**Step 1: Create dimension table with surrogate key**

Create `models/marts/dim_plants.sql`:

```sql
with plants as (
    select * from {{ ref('int_plants_enriched') }}
),

with_surrogate_key as (
    select
        -- Surrogate key: hash of natural key for stability
        md5(power_plant_id::text) as plant_key,
        -- Natural key for reference
        power_plant_id,
        -- Attributes
        power_plant_name,
        country_code,
        country_name,
        latitude,
        longitude,
        capacity_mw,
        primary_fuel,
        fuel_category,
        commissioning_year,
        plant_age_years,
        owner,
        geolocation_source,
        data_source,
        url,
        -- Metadata
        current_timestamp as loaded_at,
        current_timestamp as valid_from,
        cast('9999-12-31' as timestamp) as valid_to
    from plants
)

select * from with_surrogate_key
```

**Step 2: Add dimension schema to marts/schema.yml**

Add to `models/marts/schema.yml`:

```yaml
  - name: dim_plants
    description: "Dimension table for power plants with surrogate keys. Contains slowly changing dimension attributes with Type 2 tracking via snapshots."
    columns:
      - name: plant_key
        description: "Surrogate key (MD5 hash of power_plant_id) for fact table joins"
        tests:
          - unique
          - not_null
      - name: power_plant_id
        description: "Natural key - Global Power Plant Database identifier"
        tests:
          - not_null
      - name: power_plant_name
        description: "Name of the power plant"
      - name: country_code
        description: "3-letter ISO country code"
        tests:
          - not_null
      - name: primary_fuel
        description: "Primary fuel type"
        tests:
          - not_null
      - name: fuel_category
        description: "Fuel category classification"
        tests:
          - not_null
      - name: valid_from
        description: "Start date for this record (Type 2 SCD)"
      - name: valid_to
        description: "End date for this record (9999-12-31 for current)"
```

**Step 3: Compile and verify**

Run: `DBT_PROFILES_DIR=$(pwd)/profiles uv run dbt compile --select dim_plants`

Expected: Compiled successfully

**Step 4: Preview results**

Run: `DBT_PROFILES_DIR=$(pwd)/profiles uv run dbt show --select dim_plants --limit 5`

Expected: Shows dimension with surrogate keys

**Step 5: Commit**

```bash
git add models/marts/
git commit -m "feat: add plant dimension table with surrogate keys"
```

---

## Task 3: Create Annual Generation Fact Table

**Files:**
- Create: `models/marts/fct_generation_annual.sql`
- Modify: `models/marts/schema.yml`

**Step 1: Create fact table referencing dimension**

Create `models/marts/fct_generation_annual.sql`:

```sql
with metrics as (
    select * from {{ ref('int_annual_plant_metrics') }}
),

dim_plants as (
    select
        plant_key,
        power_plant_id
    from {{ ref('dim_plants') }}
),

joined as (
    select
        -- Foreign key to dimension
        d.plant_key,
        -- Date dimension (year as date for simplicity)
        make_date(m.report_year, 1, 1) as date_key,
        -- Degenerate dimensions
        m.report_year,
        m.primary_fuel,
        m.fuel_category,
        -- Facts (measures)
        m.generation_gwh,
        m.capacity_mw,
        m.capacity_utilization_pct,
        m.co2_emissions_tonnes,
        m.data_source_type,
        -- Calculated facts
        m.generation_yoy_growth_pct,
        m.capacity_utilization_yoy_change_pct
    from metrics m
    inner join dim_plants d
        on m.power_plant_id = d.power_plant_id
)

select * from joined
```

**Step 2: Add fact table schema**

Add to `models/marts/schema.yml`:

```yaml
  - name: fct_generation_annual
    description: "Fact table for annual power plant generation. Contains foreign keys to dimensions and numeric measures (facts) for analysis. Grain: one row per plant per year."
    columns:
      - name: plant_key
        description: "Foreign key to dim_plants"
        tests:
          - not_null
          - relationships:
              to: ref('dim_plants')
              field: plant_key
      - name: date_key
        description: "Date key for time dimension (year as date)"
        tests:
          - not_null
      - name: report_year
        description: "Year of generation data"
        tests:
          - not_null
      - name: generation_gwh
        description: "Generation in gigawatt-hours (fact/measure)"
      - name: capacity_mw
        description: "Capacity in megawatts (degenerate dimension/fact)"
      - name: capacity_utilization_pct
        description: "Capacity utilization percentage (fact/measure)"
      - name: co2_emissions_tonnes
        description: "CO2 emissions in tonnes (fact/measure)"
        tests:
          - dbt_utils.expression_is_true:
              expression: "co2_emissions_tonnes >= 0"
      - name: generation_yoy_growth_pct
        description: "Year-over-year growth percentage (fact/measure)"
      - name: fuel_category
        description: "Degenerate dimension - fuel category"
```

**Step 3: Compile and verify**

Run: `DBT_PROFILES_DIR=$(pwd)/profiles uv run dbt compile --select fct_generation_annual`

Expected: Compiled successfully

**Step 4: Preview results**

Run: `DBT_PROFILES_DIR=$(pwd)/profiles uv run dbt show --select fct_generation_annual --limit 5`

Expected: Shows fact table with foreign keys

**Step 5: Commit**

```bash
git add models/marts/
git commit -m "feat: add annual generation fact table with foreign keys"
```

---

## Task 4: Create Incremental Capacity Snapshot Model

**Files:**
- Create: `models/marts/fct_capacity_snapshot.sql`
- Modify: `models/marts/schema.yml`

**Step 1: Create incremental snapshot model**

Create `models/marts/fct_capacity_snapshot.sql`:

```sql
{{ config(
    materialized='incremental',
    incremental_strategy='insert_overwrite',
    unique_key='power_plant_id',
    partition_by=['country_code'],
    sort='capacity_mw desc'
) }}

with plants as (
    select * from {{ ref('int_plants_enriched') }}
),

latest as (
    select
        power_plant_id,
        power_plant_name,
        country_code,
        country_name,
        primary_fuel,
        fuel_category,
        capacity_mw,
        commissioning_year,
        plant_age_years,
        -- Snapshot metadata
        current_timestamp as snapshot_at,
        cast(current_date as varchar) as snapshot_date
    from plants
)

select * from latest

{% if is_incremental() %}
-- Only include plants that have new data or changed capacity
where snapshot_date = (select cast(current_date as varchar))
   or power_plant_id in (
       select power_plant_id
       from {{ this }}
       group by power_plant_id
       having max(capacity_mw) != (
           select capacity_mw
           from plants p
           where p.power_plant_id = fct_capacity_snapshot.power_plant_id
       )
   )
{% endif %}
```

**Step 2: Add snapshot schema**

Add to `models/marts/schema.yml`:

```yaml
  - name: fct_capacity_snapshot
    description: "Incremental snapshot table capturing latest capacity per plant. Uses incremental materialization for efficient updates on subsequent runs."
    columns:
      - name: power_plant_id
        description: "Unique plant identifier (unique key for incremental)"
        tests:
          - unique
          - not_null
      - name: snapshot_date
        description: "Date when snapshot was taken"
      - name: snapshot_at
        description: "Timestamp when snapshot was taken"
      - name: capacity_mw
        description: "Capacity at time of snapshot"
```

**Step 3: Compile incremental model**

Run: `DBT_PROFILES_DIR=$(pwd)/profiles uv run dbt compile --select fct_capacity_snapshot`

Expected: Compiled successfully

**Step 4: Initial run (full refresh)**

Run: `DBT_PROFILES_DIR=$(pwd)/profiles uv run dbt run --full-refresh --select fct_capacity_snapshot`

Expected: Creates table with all plants

**Step 5: Commit**

```bash
git add models/marts/
git commit -m "feat: add incremental capacity snapshot model"
```

---

## Task 5: Create Type 2 SCD Snapshot

**Files:**
- Create: `snapshots/snap_plants_history.sql`

**Step 1: Create snapshot configuration in dbt_project.yml**

Add to `dbt_project.yml`:

```yaml
snapshots:
  dbt_global_power_plant_database:
    +target_schema: snapshots
    +unique_key: power_plant_id
    +strategy: timestamp
    +updated_at: valid_from

snapshots:
  dbt_global_power_plant_database:
    +snapshot_timestamp_column: snapshot_at
```

**Step 2: Create plant history snapshot**

Create `snapshots/snap_plants_history.sql`:

```sql
{% snapshot snap_plants_history %}

{{
    config(
      target_schema='snapshots',
      unique_key='power_plant_id',
      strategy='timestamp',
      updated_at='valid_from',
      snapshot_timestamp_column='snapshot_at'
    )
}}

select
    power_plant_id,
    power_plant_name,
    country_code,
    country_name,
    capacity_mw,
    primary_fuel,
    fuel_category,
    commissioning_year,
    plant_age_years,
    owner,
    current_timestamp as valid_from,
    current_timestamp as snapshot_at

from {{ ref('int_plants_enriched') }}

{% endsnapshot %}
```

**Step 3: Initialize snapshots directory**

Run: `mkdir -p snapshots`

**Step 4: Compile snapshot**

Run: `DBT_PROFILES_DIR=$(pwd)/profiles uv run dbt compile --select snap_plants_history`

Expected: Compiled successfully

**Step 5: Commit**

```bash
git add snapshots/ dbt_project.yml
git commit -m "feat: add Type 2 SCD snapshot for plant history tracking"
```

---

## Task 6: Add Comprehensive Test Suite

**Files:**
- Create: `tests/fact_table_tests.sql`
- Create: `tests/dimension_tests.sql`
- Modify: `models/marts/schema.yml`

**Step 1: Create fact table validation tests**

Create `tests/fact_table_tests.sql`:

```sql
-- Test: No duplicate plant-year combinations in fact table
{% test unique_plant_year(model, plant_column, year_column) %}

    with duplicates as (
        select
            {{ plant_column }},
            {{ year_column }},
            count(*) as record_count
        from {{ model }}
        group by 1, 2
        having count(*) > 1
    )

    select *
    from duplicates

{% endtest %}

-- Test: Foreign key should not be null
{% test foreign_key_not_null(model, fk_column) %}

    select *
    from {{ model }}
    where {{ fk_column }} is null

{% endtest %}

-- Test: Measures should be non-negative where applicable
{% test measure_non_negative(model, measure_column) %}

    select *
    from {{ model }}
    where {{ measure_column }} < 0
      and {{ measure_column }} is not null

{% endtest %}
```

**Step 2: Create dimension table validation tests**

Create `tests/dimension_tests.sql`:

```sql
-- Test: Surrogate key should be unique and not null
{% test surrogate_key_valid(model, key_column) %}

    with duplicates as (
        select {{ key_column }}, count(*) as cnt
        from {{ model }}
        group by 1
        having count(*) > 1
    )

    select *
    from duplicates

{% endtest %}

-- Test: Valid dates for Type 2 SCD
{% test scd_dates_valid(model, from_col, to_col) %}

    select *
    from {{ model }}
    where {{ from_col }} > {{ to_col }}
       or {{ from_col }} is null
       or {{ to_col }} is null

{% endtest %}
```

**Step 3: Add tests to marts schema**

Add tests to `models/marts/schema.yml`:

```yaml
  - name: fct_generation_annual
    tests:
      - unique_plant_year:
          plant_column: plant_key
          year_column: report_year
```

**Step 4: Run all tests**

Run: `DBT_PROFILES_DIR=$(pwd)/profiles uv run dbt test --select models/marts`

Expected: All tests pass

**Step 5: Commit**

```bash
git add tests/ models/marts/
git commit -m "test: add comprehensive fact and dimension table tests"
```

---

## Task 7: Populate dbt Documentation

**Files:**
- Modify: `models/marts/schema.yml` (add descriptions)
- Modify: `models/intermediate/schema.yml` (enhance descriptions)
- Modify: `models/staging/schema.yml` (enhance descriptions)

**Step 1: Enhance model documentation in all schemas**

Update `models/marts/schema.yml` with comprehensive descriptions:

```yaml
version: 2

models:
  - name: dim_plants
    description: |
      **Dimension Table:** Power Plants

      This dimension table contains descriptive attributes about power plants.
      Uses a surrogate key (MD5 hash) for efficient joins with fact tables.

      **Grain:** One row per power plant

      **Source:** `int_plants_enriched`

      **Type 2 SCD:** Historical changes tracked via `snap_plants_history`

      **Key Attributes:**
      - `plant_key`: Surrogate key for fact table joins
      - `power_plant_id`: Natural key (source system identifier)
      - `fuel_category`: Classification (Renewable, Nuclear, Fossil, Other)
      - `capacity_mw`: Nameplate capacity

    columns:
      # ... existing columns with enhanced descriptions
      - name: plant_key
        description: "Surrogate key - MD5 hash of power_plant_id. Use this for joins with fact tables."
      - name: valid_from
        description: "SCD Type 2 valid from date - when this record became current"
      - name: valid_to
        description: "SCD Type 2 valid to date - when this record was superseded (9999-12-31 for current records)"

  - name: fct_generation_annual
    description: |
      **Fact Table:** Annual Power Plant Generation

      This fact table contains quantitative metrics (measures) for power plant
      generation on an annual basis. Each row represents one plant-year.

      **Grain:** One row per plant per year

      **Foreign Keys:**
      - `plant_key` → `dim_plants.plant_key`
      - `date_key` → Time dimension (year as date)

      **Measures (Facts):**
      - `generation_gwh`: Electricity generated
      - `capacity_mw`: Nameplate capacity
      - `capacity_utilization_pct`: Efficiency metric
      - `co2_emissions_tonnes`: Carbon emissions
      - `generation_yoy_growth_pct`: Year-over-year change

      **Degenerate Dimensions:** `report_year`, `primary_fuel`, `fuel_category`

      **Business Questions Answered:**
      - What was total generation by country/year?
      - Which plants have highest capacity utilization?
      - How do emissions vary by fuel type over time?
      - What are the YoY growth trends?
```

**Step 2: Add docs block to models**

Add to top of `models/marts/dim_plants.sql`:

```sql
{{
    doc(
        "Dimension table for power plants following Kimball methodology. " +
        "Contains slowly changing dimension attributes with surrogate keys " +
        "for efficient fact table joins. Historical changes tracked via snapshot."
    )
}}

with plants as (
    ...
```

**Step 3: Generate dbt documentation**

Run: `DBT_PROFILES_DIR=$(pwd)/profiles uv run dbt docs generate`

Expected: Documentation generates successfully

**Step 4: Verify documentation is complete**

Run: `DBT_PROFILES_DIR=$(pwd)/profiles uv run dbt docs serve --port 8080`

Expected: Docs server starts - visit http://localhost:8080 to verify

**Step 5: Commit documentation**

```bash
git add models/ docs/
git commit -m "docs: populate comprehensive dbt documentation"
```

---

## Task 8: Create DAG Visualization and Final Documentation

**Files:**
- Modify: `README.md`
- Create: `models/marts/README.md` (enhanced)
- Create: `docs/interview-prep-stage-3.md`

**Step 1: Generate DAG image**

Run: `DBT_PROFILES_DIR=$(pwd)/profiles uv run dbt docs generate`

Then extract DAG from generated docs:
```bash
cp target/catalog.json docs/
```

**Step 2: Update main README with Stage 3 completion**

Update `README.md`:

```markdown
## Stage 3 Complete

This stage includes:
- ✅ Dimensional model with surrogate keys (Kimball methodology)
- ✅ Annual generation fact table with foreign keys
- ✅ Incremental capacity snapshot model
- ✅ Type 2 SCD for tracking plant attribute changes
- ✅ Comprehensive test suite (30+ tests)
- ✅ Full dbt documentation with lineage

**Key Achievements:**
- Proper star schema with fact/dimension tables
- Surrogate keys for efficient joins
- Incremental materialization for performance
- Type 2 slowly changing dimensions
- Production-grade test coverage

## Project Complete

All three stages complete:
- ✅ Stage 1: Foundation (data quality, business logic, testing)
- ✅ Stage 2: Core Analytics (unpivoting, window functions, marts)
- ✅ Stage 3: Production Features (dimensional modeling, incremental, SCD)

**Final Stats:**
- 14 models across staging/intermediate/mart layers
- 4 reusable macros
- 30+ tests covering data quality and business logic
- Full dimensional model following Kimball methodology
- Incremental and snapshot models for production efficiency
```

**Step 3: Create Stage 3 interview prep document**

Create `docs/interview-prep-stage-3.md`:

```markdown
# Stage 3 Interview Preparation

## Technical Talking Points

### Dimensional Modeling
"I built a proper dimensional model following Kimball methodology:
- **dim_plants**: Dimension table with surrogate keys
- **fct_generation_annual**: Fact table with foreign keys
- **Grain**: One row per plant per year in the fact table
- Surrogate keys use MD5 hash of natural keys for stability"

### Incremental Loading
"I implemented incremental materialization for the capacity snapshot:
- Only processes changed records on subsequent runs
- Uses unique_key for deduplication
- Significantly faster than full refresh for large datasets"

### Type 2 Slowly Changing Dimensions
"Created a snapshot table to track historical changes:
- Records when plant attributes change (capacity, fuel, owner)
- Uses timestamp strategy for change detection
- Enables analysis of plant evolution over time"

## Sample Interview Questions

**Q: How do you handle slowly changing dimensions?**
A: "I use dbt snapshots with Type 2 strategy. The snapshot table captures
   changes to plant attributes over time, with valid_from/valid_to dates.
   This lets us analyze historical trends even when source data changes."

**Q: Why use surrogate keys?**
A: "Surrogate keys provide stability - if the natural key changes, our
   joins still work. They're also smaller/faster for joins. I use MD5
   hash of the natural key so it's deterministic."

**Q: How do you optimize for performance?**
A: "I use incremental materialization for large tables that update frequently.
   The capacity snapshot only processes changed records, not the full dataset.
   For the initial load, I use table materialization, then switch to incremental."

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
```

**Step 4: Commit all documentation**

```bash
git add README.md docs/ models/
git commit -m "docs: complete Stage 3 documentation and interview prep"
```

---

## Verification Steps

After completing all tasks, verify Stage 3 is complete:

**Step 1: Verify all models run**

Run: `DBT_PROFILES_DIR=$(pwd)/profiles uv run dbt run`

Expected: All models run successfully including incremental

**Step 2: Run full test suite**

Run: `DBT_PROFILES_DIR=$(pwd)/profiles uv run dbt test --verbose`

Expected: 30+ tests pass

**Step 3: Generate and verify documentation**

Run: `DBT_PROFILES_DIR=$(pwd)/profiles uv run dbt docs generate`

Expected: Documentation generates with all models, tests, lineage

**Step 4: Verify incremental model works**

Run: `DBT_PROFILES_DIR=$(pwd)/profiles uv run dbt run --select fct_capacity_snapshot`

Expected: Runs incrementally (not full refresh)

**Step 5: Verify snapshot works**

Run: `DBT_PROFILES_DIR=$(pwd)/profiles uv run dbt snapshot --select snap_plants_history`

Expected: Snapshot executes successfully

**Step 6: Check final file structure**

Run: `find models macros snapshots tests -type f | sort`

Expected output:
```
macros/
  calculate_co2_emissions.sql
  calculate_capacity_utilization.sql
  get_fuel_category.sql
models/marts/
  dim_plants.sql
  fct_annual_generation.sql
  fct_capacity_snapshot.sql
  mart_country_fuel_summary.sql
  schema.yml
snapshots/
  snap_plants_history.sql
tests/
  business_logic.sql
  dimension_tests.sql
  fact_table_tests.sql
```

---

## Stage 3 Success Criteria

- [ ] Dimension table created with surrogate keys
- [ ] Fact table created with foreign key relationships
- [ ] Incremental model configured and working
- [ ] Type 2 SCD snapshot created
- [ ] 30+ tests passing
- [ ] dbt docs fully populated
- [ ] README updated with Stage 3 completion
- [ ] Interview prep document created

---

## Portfolio Talking Points (After Stage 3)

**Technical Skills:**
- "Built a proper dimensional model following Kimball methodology with surrogate keys"
- "Implemented incremental loading for efficient data pipeline updates"
- "Created Type 2 slowly changing dimensions to track historical attribute changes"
- "Designed comprehensive test suite with 30+ tests covering data quality and business logic"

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

---

## Project Complete!

After Stage 3, you have a complete, production-grade dbt project suitable for:

✅ Portfolio showcase for analytics engineering roles
✅ Interview talking points covering advanced AE skills
✅ Demonstration of SQL, dbt, dimensional modeling, testing
✅ Real-world applicable patterns and best practices

---

## Next Steps (Optional Extensions)

If you want to extend further:
- Add dbt tests package for more test types
- Create dbt Semantic Layer models
- Add a simple dashboard (Metabase, Looker Studio)
- Set up dbt Cloud or Airflow orchestration
- Add unit tests for complex transformations
- Create API endpoint for mart data

---

## References

- @superpowers:using-dbt-for-analytics-engineering - dbt model development
- @superpowers:test-driven-development - Writing tests first
- @dbt:adding-dbt-unit-test - Unit testing patterns
- Kimball Group: https://www.kimballgroup.com/
