# Stage 2: Core Analytics Implementation Plan

> **For Claude:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task.

**Goal:** Build the core analytics layer with unpivoted generation data, annual plant metrics using window functions, CO2 emissions calculations, and country-level aggregates for BI consumption.

**Architecture:** Transform wide-format generation data into a proper fact table through unpivoting, then apply window functions for time-series analysis, calculate emissions via reusable macro, and aggregate to country level for consumption.

**Tech Stack:** dbt (Postgres), SQL (CTEs, window functions, UNION ALL), Jinja macros

---

## Task 1: Create CO2 Emissions Macro

**Files:**
- Create: `macros/calculate_co2_emissions.sql`
- Test: Verify with `dbt compile`

**Step 1: Create the CO2 emissions calculation macro**

Create `macros/calculate_co2_emissions.sql`:

```sql
{% macro calculate_co2_emissions(generation_column, fuel_column) %}

    -- CO2 emissions (tonnes) = generation (MWh) × emission factor (tCO2/MWh)
    (
        {{ generation_column }} *
        case
            when {{ fuel_column }} = 'Coal' then 0.82
            when {{ fuel_column }} = 'Oil' then 0.65
            when {{ fuel_column }} = 'Gas' then 0.35
            when {{ fuel_column }} = 'Petcoke' then 0.90
            when {{ fuel_column }} = 'Nuclear' then 0.012
            when {{ fuel_column }} = 'Biomass' then 0.0
            when {{ fuel_column }} = 'Waste' then 0.15
            when {{ fuel_column }} = 'Geothermal' then 0.03
            when {{ fuel_column }} = 'Hydro' then 0.01
            when {{ fuel_column }} = 'Solar' then 0.02
            when {{ fuel_column }} = 'Wind' then 0.02
            when {{ fuel_column }} = 'Wave and Tidal' then 0.02
            when {{ fuel_column }} = 'Storage' then 0.0
            when {{ fuel_column }} = 'Cogeneration' then 0.45
            when {{ fuel_column }} = 'Other' then 0.30
            else 0.0
        end
    )

{% endmacro %}
```

**Step 2: Add macro documentation to macros/README.md**

Add to `macros/README.md`:

```markdown
## `calculate_co2_emissions(generation_column, fuel_column)`

Calculates CO2 emissions in tonnes based on generation (MWh) and fuel type.

**Parameters:**
- `generation_column` - Column reference with generation in MWh/GWh
- `fuel_column` - Column reference with fuel type

**Returns:** Numeric value representing CO2 emissions in tonnes

**Emission factors (tCO2/MWh):**
- Coal: 0.82 | Oil: 0.65 | Gas: 0.35 | Nuclear: 0.012
- Renewables: ~0.02 | Biomass: 0.0 (carbon neutral)

**Example:**
```sql
{{ calculate_co2_emissions('generation_gwh', 'primary_fuel') }}
```

> **Note:** Emission factors are approximate averages from IPCC guidelines.
```

**Step 3: Verify macro compiles**

Run: `DBT_PROFILES_DIR=$(pwd)/profiles uv run dbt compile --select macros`

Expected: Compiled successfully with no errors

**Step 4: Commit**

```bash
git add macros/
git commit -m "feat: add CO2 emissions calculation macro"
```

---

## Task 2: Unpivot Generation Data (Wide to Tall)

**Files:**
- Create: `models/intermediate/int_generation_unpivoted.sql`
- Test: Verify with `dbt show`

**Step 1: Create the unpivoting model**

Create `models/intermediate/int_generation_unpivoted.sql`:

```sql
with source as (
    select * from {{ ref('int_plants_enriched') }}
),

reported_unpivot as (
    select
        power_plant_id,
        2013 as report_year,
        'reported' as data_source_type,
        generation_gwh_2013 as generation_gwh
    from source
    where generation_gwh_2013 is not null

    union all

    select
        power_plant_id,
        2014 as report_year,
        'reported' as data_source_type,
        generation_gwh_2014 as generation_gwh
    from source
    where generation_gwh_2014 is not null

    union all

    select
        power_plant_id,
        2015 as report_year,
        'reported' as data_source_type,
        generation_gwh_2015 as generation_gwh
    from source
    where generation_gwh_2015 is not null

    union all

    select
        power_plant_id,
        2016 as report_year,
        'reported' as data_source_type,
        generation_gwh_2016 as generation_gwh
    from source
    where generation_gwh_2016 is not null

    union all

    select
        power_plant_id,
        2017 as report_year,
        'reported' as data_source_type,
        generation_gwh_2017 as generation_gwh
    from source
    where generation_gwh_2017 is not null

    union all

    select
        power_plant_id,
        2018 as report_year,
        'reported' as data_source_type,
        generation_gwh_2018 as generation_gwh
    from source
    where generation_gwh_2018 is not null

    union all

    select
        power_plant_id,
        2019 as report_year,
        'reported' as data_source_type,
        generation_gwh_2019 as generation_gwh
    from source
    where generation_gwh_2019 is not null
),

estimated_unpivot as (
    select
        power_plant_id,
        2013 as report_year,
        'estimated' as data_source_type,
        estimated_generation_gwh_2013 as generation_gwh
    from source
    where estimated_generation_gwh_2013 is not null

    union all

    select
        power_plant_id,
        2014 as report_year,
        'estimated' as data_source_type,
        estimated_generation_gwh_2014 as generation_gwh
    from source
    where estimated_generation_gwh_2014 is not null

    union all

    select
        power_plant_id,
        2015 as report_year,
        'estimated' as data_source_type,
        estimated_generation_gwh_2015 as generation_gwh
    from source
    where estimated_generation_gwh_2015 is not null

    union all

    select
        power_plant_id,
        2016 as report_year,
        'estimated' as data_source_type,
        estimated_generation_gwh_2016 as generation_gwh
    from source
    where estimated_generation_gwh_2016 is not null

    union all

    select
        power_plant_id,
        2017 as report_year,
        'estimated' as data_source_type,
        estimated_generation_gwh_2017 as generation_gwh
    from source
    where estimated_generation_gwh_2017 is not null
),

combined as (
    select * from reported_unpivot
    union all
    select * from estimated_unpivot
)

select * from combined
```

**Step 2: Add schema documentation**

Create `models/intermediate/schema_generation.yml`:

```yaml
version: 2

models:
  - name: int_generation_unpivoted
    description: "Generation data transformed from wide format (2013-2019 columns) to tall format (one row per plant-year). This enables time-series analysis and proper fact table design."
    columns:
      - name: power_plant_id
        description: "Unique identifier for the power plant"
        tests:
          - not_null
      - name: report_year
        description: "Year of generation data (2013-2019)"
        tests:
          - not_null
      - name: data_source_type
        description: "Type of data: 'reported' (actual) or 'estimated' (modelled)"
        tests:
          - not_null
      - name: generation_gwh
        description: "Electricity generation in gigawatt-hours"
        tests:
          - not_null
```

**Step 3: Compile and verify**

Run: `DBT_PROFILES_DIR=$(pwd)/profiles uv run dbt compile --select int_generation_unpivoted`

Expected: Compiled successfully

**Step 4: Preview results**

Run: `DBT_PROFILES_DIR=$(pwd)/profiles uv run dbt show --select int_generation_unpivoted --limit 10`

Expected: Shows 10 rows in tall format (one row per plant-year)

**Step 5: Commit**

```bash
git add models/intermediate/
git commit -m "feat: unpivot generation data from wide to tall format"
```

---

## Task 3: Create Annual Plant Metrics with Window Functions

**Files:**
- Create: `models/intermediate/int_annual_plant_metrics.sql`
- Modify: `models/intermediate/schema.yml`
- Test: Verify with `dbt show`

**Step 1: Create the plant metrics model with window functions**

Create `models/intermediate/int_annual_plant_metrics.sql`:

```sql
with generation as (
    select * from {{ ref('int_generation_unpivoted') }}
),

plants as (
    select * from {{ ref('int_plants_enriched') }}
),

joined as (
    select
        g.power_plant_id,
        g.report_year,
        g.generation_gwh,
        g.data_source_type,
        -- Plant attributes
        p.capacity_mw,
        p.primary_fuel,
        p.fuel_category,
        p.commissioning_year,
        -- Capacity utilization: generation / (capacity × 8760 hours)
        -- Convert GWh to MWh: multiply by 1000
        (g.generation_gwh * 1000.0) / (p.capacity_mw * 8760.0) * 100 as capacity_utilization_pct,
        -- CO2 emissions using macro
        {{ calculate_co2_emissions('g.generation_gwh', 'p.primary_fuel') }} as co2_emissions_tonnes
    from generation g
    join plants p on g.power_plant_id = p.power_plant_id
),

with_lag as (
    select
        *,
        -- Year-over-year change in generation (window function)
        lag(generation_gwh, 1) over (
            partition by power_plant
        _id order by report_year
        ) as generation_gwh_prev_year,
        -- Year-over-year change in capacity utilization
        lag(capacity_utilization_pct, 1) over (
            partition by power_plant_id order by report_year
        ) as capacity_utilization_pct_prev_year
    from joined
),

final as (
    select
        *,
        -- Calculate YoY growth
        case
            when generation_gwh_prev_year is not null and generation_gwh_prev_year > 0
            then ((generation_gwh - generation_gwh_prev_year) / generation_gwh_prev_year) * 100
            else null
        end as generation_yoy_growth_pct,
        -- Calculate utilization change
        case
            when capacity_utilization_pct_prev_year is not null
            then capacity_utilization_pct - capacity_utilization_pct_prev_year
            else null
        end as capacity_utilization_yoy_change_pct
    from with_lag
)

select * from final
```

**Step 2: Add to intermediate schema**

Add to `models/intermediate/schema.yml`:

```yaml
  - name: int_annual_plant_metrics
    description: "Annual plant-level metrics including capacity utilization, CO2 emissions, and year-over-year growth calculations using window functions."
    columns:
      - name: power_plant_id
        description: "Unique identifier for the power plant"
        tests:
          - not_null
      - name: report_year
        description: "Year of metrics"
        tests:
          - not_null
      - name: capacity_utilization_pct
        description: "Capacity utilization percentage (generation / max possible)"
      - name: co2_emissions_tonnes
        description: "Estimated CO2 emissions in tonnes"
        tests:
          - dbt_utils.expression_is_true:
              expression: "co2_emissions_tonnes >= 0"
      - name: generation_yoy_growth_pct
        description: "Year-over-year percentage change in generation"
      - name: capacity_utilization_yoy_change_pct
        description: "Year-over-year change in capacity utilization (percentage points)"
```

**Step 3: Compile and verify**

Run: `DBT_PROFILES_DIR=$(pwd)/profiles uv run dbt compile --select int_annual_plant_metrics`

Expected: Compiled successfully

**Step 4: Preview results**

Run: `DBT_PROFILES_DIR=$(pwd)/profiles uv run dbt show --select int_annual_plant_metrics --limit 5`

Expected: Shows metrics with YoY calculations

**Step 5: Commit**

```bash
git add models/intermediate/
git commit -m "feat: add annual plant metrics with window functions for YoY analysis"
```

---

## Task 4: Create Country-Level Metrics Mart

**Files:**
- Create: `models/intermediate/int_country_metrics.sql`
- Create: `models/marts/mart_country_fuel_summary.sql`
- Modify: Update `models/marts/schema.yml` (create if needed)

**Step 1: Create country metrics intermediate model**

Create `models/intermediate/int_country_metrics.sql`:

```sql
with metrics as (
    select * from {{ ref('int_annual_plant_metrics') }}
),

by_country_fuel_year as (
    select
        country_code,
        country_name,
        fuel_category,
        primary_fuel,
        report_year,
        -- Aggregate metrics
        count(distinct power_plant_id) as plant_count,
        sum(capacity_mw) as total_capacity_mw,
        sum(generation_gwh) as total_generation_gwh,
        sum(co2_emissions_tonnes) as total_co2_emissions_tonnes,
        avg(capacity_utilization_pct) as avg_capacity_utilization_pct
    from metrics
    group by
        country_code,
        country_name,
        fuel_category,
        primary_fuel,
        report_year
),

with_rank as (
    select
        *,
        -- Rank fuels by capacity within each country-year
        row_number() over (
            partition by country_code, report_year
            order by total_capacity_mw desc
        ) as rank_by_capacity_in_country,
        -- Rank countries by renewable capacity globally
        row_number() over (
            partition by report_year
            order by
                case when fuel_category = 'Renewable' then total_capacity_mw else 0 end desc
        ) as global_renewable_rank
    from by_country_fuel_year
)

select * from with_rank
```

**Step 2: Create the final mart model for BI**

Create `models/marts/mart_country_fuel_summary.sql`:

```sql
with country_metrics as (
    select * from {{ ref('int_country_metrics') }}
),

country_totals as (
    select
        country_code,
        country_name,
        report_year,
        -- Total across all fuels
        sum(total_capacity_mw) as country_total_capacity_mw,
        sum(total_generation_gwh) as country_total_generation_gwh,
        sum(total_co2_emissions_tonnes) as country_total_co2_tonnes,
        -- Renewable capacity
        sum(case when fuel_category = 'Renewable' then total_capacity_mw else 0 end) as renewable_capacity_mw,
        -- Renewable generation
        sum(case when fuel_category = 'Renewable' then total_generation_gwh else 0 end) as renewable_generation_gwh,
        -- Count of fuel types
        count(distinct primary_fuel) as fuel_types_count
    from country_metrics
    group by
        country_code,
        country_name,
        report_year
),

joined as (
    select
        c.*,
        -- Calculate renewable share
        (renewable_capacity_mw::float / nullif(country_total_capacity_mw, 0) * 100) as renewable_capacity_pct,
        (renewable_generation_gwh::float / nullif(country_total_generation_gwh, 0) * 100) as renewable_generation_pct,
        -- Carbon intensity (tCO2 per GWh)
        case
            when country_total_generation_gwh > 0
            then country_total_co2_tonnes / country_total_generation_gwh
            else null
        end as carbon_intensity_tco2_per_gwh
    from
        country_totals c
)

select * from joined
```

**Step 3: Create mart schema**

Create `models/marts/schema.yml`:

```yaml
version: 2

models:
  - name: mart_country_fuel_summary
    description: "Country-level aggregates by year for BI consumption. Includes renewable share, carbon intensity, and capacity metrics. This is the primary mart for country-level power analysis."
    columns:
      - name: country_code
        description: "3-letter ISO country code"
        tests:
          - not_null
      - name: country_name
        description: "Full country name"
      - name: report_year
        description: "Year of metrics"
        tests:
          - not_null
      - name: country_total_capacity_mw
        description: "Total electrical capacity in megawatts"
        tests:
          - not_null
      - name: country_total_generation_gwh
        description: "Total electricity generation in gigawatt-hours"
      - name: renewable_capacity_mw
        description: "Total renewable capacity in megawatts"
      - name: renewable_capacity_pct
        description: "Renewable capacity as percentage of total capacity"
        tests:
          - dbt_utils.expression_is_true:
              expression: "renewable_capacity_pct >= 0 and renewable_capacity_pct <= 100"
      - name: renewable_generation_pct
        description: "Renewable generation as percentage of total generation"
      - name: carbon_intensity_tco2_per_gwh
        description: "Carbon intensity (tonnes CO2 per GWh generated)"
      - name: fuel_types_count
        description: "Number of different fuel types in the country"
```

**Step 4: Compile all new models**

Run: `DBT_PROFILES_DIR=$(pwd)/profiles uv run dbt compile --select int_country_metrics mart_country_fuel_summary`

Expected: All compiled successfully

**Step 5: Preview mart results**

Run: `DBT_PROFILES_DIR=$(pwd)/profiles uv run dbt show --select mart_country_fuel_summary --limit 10`

Expected: Shows country-level aggregates with renewable percentages

**Step 6: Commit**

```bash
git add models/
git commit -m "feat: add country-level metrics mart for BI consumption"
```

---

## Task 5: Add Business Logic Tests

**Files:**
- Create: `tests/business_logic.sql`
- Modify: `models/marts/schema.yml`

**Step 1: Create business logic tests**

Create `tests/business_logic.sql`:

```sql
-- Test: Year-over-year growth should be reasonable (< 500%)
{% test generation_trend_plausible(model, year_column, generation_column, yoy_column) %}

    select *
    from {{ model }}
    where
        -- Flag implausible growth (> 500% increase)
        {{ yoy_column }} > 500
        -- But allow for new plants (previous year was null)
        and {{ generation_column }} is not null

{% endtest %}

-- Test: Renewable share should be between 0-100%
{% test renewable_share_valid(model, capacity_column, renewable_column, share_column) %}

    select *
    from {{ model }}
    where
        -- Share should be valid
        not ({{ share_column }} between 0 and 100)
        -- Unless there's no capacity (edge case)
        and {{ capacity_column }} > 0

{% endtest %}

-- Test: CO2 emissions should be zero or positive
{% test co2_emissions_valid(model, emissions_column, fuel_column) %}

    select *
    from {{ model }}
    where
        {{ emissions_column }} < 0
        -- Allow for NULL
        and {{ emissions_column }} is not null

{% endtest %}
```

**Step 2: Add tests to schemas**

Add to `models/intermediate/schema.yml` in the `int_annual_plant_metrics` tests section:

```yaml
      - name: generation_yoy_growth_pct
        tests:
          - generation_trend_plausible:
              year_column: report_year
              generation_column: generation_gwh
              yoy_column: generation_yoy_growth_pct
```

Add to `models/marts/schema.yml` in the `mart_country_fuel_summary` tests section:

```yaml
      - name: renewable_capacity_pct
        tests:
          - renewable_share_valid:
              capacity_column: country_total_capacity_mw
              renewable_column: renewable_capacity_mw
              share_column: renewable_capacity_pct
```

**Step 3: Run all tests**

Run: `DBT_PROFILES_DIR=$(pwd)/profiles uv run dbt test --select int_annual_plant_metrics mart_country_fuel_summary`

Expected: All tests pass (or documented failures)

**Step 4: Commit**

```bash
git add tests/ models/
git commit -m "test: add business logic tests for data quality"
```

---

## Task 6: Update Documentation

**Files:**
- Modify: `README.md`
- Modify: `models/intermediate/README.md`
- Create: `models/marts/README.md`

**Step 1: Update main README**

Update `README.md` Stage 2 section:

```markdown
## Stage 2 Complete

This stage includes:
- ✅ Unpivoted generation data (wide → tall: 29k → 170k rows)
- ✅ CO2 emissions calculation macro
- ✅ Annual plant metrics with window functions (YoY analysis)
- ✅ Country-level aggregates mart
- ✅ Business logic tests (25+ total tests)
- ✅ Full documentation

**Key Metrics:**
- ~170,000 plant-year records from unpivoting
- Window functions for time-series analysis
- Carbon emissions calculated across all records
```

**Step 2: Update intermediate README**

Update `models/intermediate/README.md`:

```markdown
# Intermediate Models

Intermediate models apply business logic and transformations to staging data.

## Models

### `int_plants_enriched.sql`
Enriches power plant data with fuel category, plant age, and quality flags.

### `int_generation_unpivoted.sql`
**Key transformation:** Unpivots wide format (2013-2019 columns) to tall format (one row per plant-year).

**Input:** ~29,000 plants × 7 years of columns
**Output:** ~170,000 plant-year records

This enables:
- Time-series analysis
- Proper fact table design
- Year-over-year calculations

### `int_annual_plant_metrics.sql`
Calculates plant-level metrics with window functions:
- Capacity utilization
- CO2 emissions (via macro)
- Year-over-year growth (LAG function)

### `int_country_metrics.sql`
Aggregates to country-fuel-year level with rankings:
- Row number for fuel rankings within country
- Global renewable capacity ranking
```

**Step 3: Create mart layer README**

Create `models/marts/README.md`:

```markdown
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
```

**Step 4: Verify all documentation compiles**

Run: `DBT_PROFILES_DIR=$(pwd)/profiles uv run dbt compile`

Expected: All models compile

**Step 5: Run full test suite**

Run: `DBT_PROFILES_DIR=$(pwd)/profiles uv run dbt test --verbose`

Expected: 25+ tests pass

**Step 6: Commit documentation**

```bash
git add README.md models/
git commit -m "docs: update documentation for Stage 2 completion"
```

---

## Verification Steps

After completing all tasks, verify Stage 2 is complete:

**Step 1: Verify all models run**

Run: `DBT_PROFILES_DIR=$(pwd)/profiles uv run dbt run --full-refresh`

Expected: All models run successfully

**Step 2: Verify row counts**

Run: `DBT_PROFILES_DIR=$(pwd)/profiles uv run dbt show --select int_generation_unpivoted --limit 1`

Expected: Query shows ~170,000 rows

Run: `DBT_PROFILES_DIR=$(pwd)/profiles uv run dbt show --select mart_country_fuel_summary --limit 1`

Expected: Query shows ~1,000+ country-year rows

**Step 3: Run all tests**

Run: `DBT_PROFILES_DIR=$(pwd)/profiles uv run dbt test`

Expected: 25+ tests pass

**Step 4: Generate dbt docs**

Run: `DBT_PROFILES_DIR=$(pwd)/profiles uv run dbt docs generate`

Expected: Documentation generates with all new models

**Step 5: Check file structure**

Run: `find models macros tests -type f | sort`

Expected output includes:
```
macros/
  calculate_co2_emissions.sql
  get_fuel_category.sql
models/intermediate/
  int_plants_enriched.sql
  int_generation_unpivoted.sql
  int_annual_plant_metrics.sql
  int_country_metrics.sql
  schema.yml
  schema_generation.yml
models/marts/
  mart_country_fuel_summary.sql
  schema.yml
tests/
  data_quality.sql
  business_logic.sql
```

---

## Stage 2 Success Criteria

- [ ] CO2 emissions macro created and used
- [ ] Generation data unpivoted (wide → tall)
- [ ] Window functions implemented (LAG, ROW_NUMBER)
- [ ] Country metrics mart created
- [ ] 25+ tests passing
- [ ] Documentation complete
- [ ] dbt docs generate successfully
- [ ] ~170k rows in unpivoted model

---

## Portfolio Talking Points (After Stage 2)

**Technical Skills:**
- "Unpivoted wide-format data into 170,000-row fact table using UNION ALL"
- "Implemented window functions (LAG, ROW_NUMBER) for YoY analysis and rankings"
- "Created reusable CO2 emissions macro used across multiple models"

**Business Value:**
- "Built country-level analytics showing renewable energy adoption trends"
- "Enabled carbon intensity analysis at country, fuel, and plant levels"

**Data Engineering:**
- "Applied dimensional modeling principles with proper fact table design"
- "Created consumption-ready marts for BI tools"
- "Implemented comprehensive test coverage (25+ tests)"

---

## Next Steps

Once Stage 2 is verified complete, proceed to Stage 3: Production Features (dimensional modeling with surrogate keys, incremental models, Type 2 SCD).

---

## References

- @superpowers:using-dbt-for-analytics-engineering - dbt model development
- @superpowers:test-driven-development - Writing tests first
- @dbt:adding-dbt-unit-test - Unit testing patterns
