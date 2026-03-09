# Stage 1: Foundation Implementation Plan

> **For Claude:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task.

**Goal:** Build the foundation layer of the Power Plant Analytics Platform with improved staging, first intermediate model, fuel classification macro, and comprehensive testing.

**Architecture:** Following dbt best practices with staging → intermediate → mart layers. This stage establishes the foundation: data quality scoring in staging, business logic in intermediate, reusable macros, and a robust test suite.

**Tech Stack:** dbt (Postgres), SQL, Jinja (macros), dbt tests

---

## Task 1: Improve Staging Model with Data Quality Flags

**Files:**
- Modify: `models/staging/stg_global_power_plants.sql`
- Test: Verify with `dbt compile`

**Step 1: Add data quality score calculation to staging model**

Replace the entire content of `models/staging/stg_global_power_plants.sql` with:

```sql
with source as (
    select * from {{ ref('global_power_plant_database') }}
),

quality_flags as (
    select
        *,
        -- Count non-null critical fields
        case when country is not null then 1 else 0 end +
        case when gppd_idnr is not null then 1 else 0 end +
        case when capacity_mw is not null then 1 else 0 end +
        case when latitude is not null then 1 else 0 end +
        case when longitude is not null then 1 else 0 end +
        case when primary_fuel is not null then 1 else 0 end +
        case when commissioning_year is not null then 1 else 0 end
        as fields_present_count
    from source
),

quality_score as (
    select
        *,
        -- Calculate percentage of present fields (out of 7 critical fields)
        (fields_present_count::float / 7.0 * 100) as data_quality_score
    from quality_flags
),

casted as (
    select
        -- Identifiers
        gppd_idnr as power_plant_id,
        name as power_plant_name,

        -- Location
        country as country_code,
        country_long as country_name,
        try_cast(latitude as numeric) as latitude,
        try_cast(longitude as numeric) as longitude,
        geolocation_source,

        -- Plant characteristics
        try_cast(capacity_mw as numeric) as capacity_mw,
        primary_fuel,
        other_fuel1,
        other_fuel2,
        other_fuel3,
        try_cast(commissioning_year as integer) as commissioning_year,
        owner,

        -- Generation data (reported)
        try_cast(generation_gwh_2013 as numeric) as generation_gwh_2013,
        try_cast(generation_gwh_2014 as numeric) as generation_gwh_2014,
        try_cast(generation_gwh_2015 as numeric) as generation_gwh_2015,
        try_cast(generation_gwh_2016 as numeric) as generation_gwh_2016,
        try_cast(generation_gwh_2017 as numeric) as generation_gwh_2017,
        try_cast(generation_gwh_2018 as numeric) as generation_gwh_2018,
        try_cast(generation_gwh_2019 as numeric) as generation_gwh_2019,
        generation_data_source,

        -- Estimated generation data
        try_cast(estimated_generation_gwh_2013 as numeric) as estimated_generation_gwh_2013,
        try_cast(estimated_generation_gwh_2014 as numeric) as estimated_generation_gwh_2014,
        try_cast(estimated_generation_gwh_2015 as numeric) as estimated_generation_gwh_2015,
        try_cast(estimated_generation_gwh_2016 as numeric) as estimated_generation_gwh_2016,
        try_cast(estimated_generation_gwh_2017 as numeric) as estimated_generation_gwh_2017,

        -- Metadata
        source as data_source,
        url,
        wepp_id,
        year_of_capacity_data,
        estimated_generation_note_2013,
        estimated_generation_note_2014,
        estimated_generation_note_2015,
        estimated_generation_note_2016,
        estimated_generation_note_2017,

        -- Data quality
        data_quality_score,
        fields_present_count
    from quality_score
)

select * from casted
```

**Step 2: Compile the model to verify syntax**

Run: `DBT_PROFILES_DIR=$(pwd)/profiles uv run dbt compile --select stg_global_power_plants`

Expected: Compiled successfully with no errors

**Step 3: Update schema.yml with new columns**

Add to `models/staging/schema.yml` in the `stg_global_power_plants` columns section:

```yaml
      - name: data_quality_score
        description: "Percentage of critical fields that have values (0-100)"
      - name: fields_present_count
        description: "Count of critical fields present (out of 7)"
```

**Step 4: Commit**

```bash
git add models/staging/stg_global_power_plants.sql models/staging/schema.yml
git commit -m "feat: add data quality scoring to staging model"
```

---

## Task 2: Create Fuel Classification Macro

**Files:**
- Create: `macros/get_fuel_category.sql`
- Test: Verify with `dbt compile`

**Step 1: Create the fuel category macro**

Create `macros/get_fuel_category.sql`:

```sql
{% macro get_fuel_category(fuel_column) %}

    case
        -- Renewable sources
        when {{ fuel_column }} in ('Hydro', 'Solar', 'Wind', 'Geothermal', 'Biomass', 'Wave and Tidal', 'Storage')
            then 'Renewable'
        -- Nuclear (low carbon but not renewable)
        when {{ fuel_column }} = 'Nuclear'
            then 'Nuclear'
        -- Fossil fuels
        when {{ fuel_column }} in ('Coal', 'Gas', 'Oil', 'Petcoke', 'Cogeneration')
            then 'Fossil'
        -- Other/Unknown
        when {{ fuel_column }} in ('Other', 'Waste')
            then 'Other'
        else 'Unknown'
    end

{% endmacro %}
```

**Step 2: Test the macro compilation**

Run: `DBT_PROFILES_DIR=$(pwd)/profiles uv run dbt compile --select macros`

Expected: Compiled successfully

**Step 3: Create macro documentation**

Create `macros/README.md`:

```markdown
# Macros

## `get_fuel_category(fuel_column)`

Classifies power plant fuels into categories: Renewable, Nuclear, Fossil, Other, Unknown.

**Parameters:**
- `fuel_column` - Column reference containing fuel type

**Returns:** String value of fuel category

**Example:**
```sql
{{ get_fuel_category('primary_fuel') }} -- in SELECT clause
```

**Categories:**
- **Renewable**: Hydro, Solar, Wind, Geothermal, Biomass, Wave and Tidal, Storage
- **Nuclear**: Nuclear
- **Fossil**: Coal, Gas, Oil, Petcoke, Cogeneration
- **Other**: Other, Waste
- **Unknown**: Anything not matched
```

**Step 4: Commit**

```bash
git add macros/
git commit -m "feat: add fuel classification macro"
```

---

## Task 3: Create Intermediate Model - Enriched Plants

**Files:**
- Create: `models/intermediate/int_plants_enriched.sql`
- Create: `models/intermediate/schema.yml`
- Test: Verify with `dbt run`

**Step 1: Create the intermediate model**

Create `models/intermediate/int_plants_enriched.sql`:

```sql
with plants as (
    select * from {{ ref('stg_global_power_plants') }}
),

enriched as (
    select
        -- All original columns
        *,
        -- Classify fuel using macro
        {{ get_fuel_category('primary_fuel') }} as fuel_category,
        -- Calculate plant age (null if no commissioning year)
        case
            when commissioning_year is not null
            then extract(year from current_date) - commissioning_year
            else null
        end as plant_age_years,
        -- Flag if generation data is estimated
        case
            when generation_data_source is null
            then true
            else false
        end as has_estimated_generation,
        -- Flag if capacity is reasonable (> 0)
        case
            when capacity_mw > 0
            then true
            else false
        end as has_valid_capacity
    from plants
)

select * from enriched
```

**Step 2: Create schema documentation**

Create `models/intermediate/schema.yml`:

```yaml
version: 2

models:
  - name: int_plants_enriched
    description: "Intermediate model that enriches power plant data with derived attributes including fuel category, plant age, and quality flags."
    columns:
      - name: power_plant_id
        description: "Unique identifier for the power plant"
        tests:
          - unique
          - not_null
      - name: fuel_category
        description: "Classification of fuel type: Renewable, Nuclear, Fossil, Other, or Unknown"
        tests:
          - not_null
      - name: plant_age_years
        description: "Age of plant in years (current year - commissioning year)"
      - name: has_estimated_generation
        description: "True if generation data is estimated rather than reported"
      - name: has_valid_capacity
        description: "True if capacity_mw is greater than 0"
      - name: data_quality_score
        description: "Percentage of critical fields that have values (0-100)"
```

**Step 3: Run the model**

Run: `DBT_PROFILES_DIR=$(pwd)/profiles uv run dbt run --select int_plants_enriched`

Expected: Model runs successfully and creates table

**Step 4: Verify results with dbt show**

Run: `DBT_PROFILES_DIR=$(pwd)/profiles uv run dbt show --select int_plants_enriched --limit 5`

Expected: Shows 5 rows with new columns populated

**Step 5: Commit**

```bash
git add models/intermediate/
git commit -m "feat: add intermediate model with enriched plant attributes"
```

---

## Task 4: Add Data Quality Tests

**Files:**
- Create: `tests/data_quality.sql`
- Modify: `models/staging/schema.yml`
- Test: Verify with `dbt test`

**Step 1: Create custom data quality tests**

Create `tests/data_quality.sql`:

```sql
-- Test for reasonable commissioning year range
test: valid_commissioning_year {
    {% if execute %}
        {% set current_year = modules.datetime.date.today().year %}
    {% endif %}

    commissioning_year >= 1900 and commissioning_year <= {{ current_year }}
}

-- Test for valid latitude range
test: valid_latitude {
    latitude >= -90 and latitude <= 90
}

-- Test for valid longitude range
test: valid_longitude {
    longitude >= -180 and longitude <= 180
}

-- Test for positive capacity
test: positive_capacity {
    capacity_mw > 0
}
```

**Step 2: Add custom tests to schema.yml**

Add to `models/staging/schema.yml` in the `stg_global_power_plants` tests section:

```yaml
      - name: commissioning_year
        description: "Year the power plant was commissioned"
        tests:
          - valid_commissioning_year
      - name: latitude
        description: "Latitude of the power plant location"
        tests:
          - not_null
          - valid_latitude
      - name: longitude
        description: "Longitude of the power plant location"
        tests:
          - not_null
          - valid_longitude
      - name: capacity_mw
        description: "Electrical generating capacity in megawatts"
        tests:
          - not_null
          - positive_capacity
```

**Step 3: Add business logic tests to intermediate schema**

Add to `models/intermediate/schema.yml`:

```yaml
      - name: fuel_category
        description: "Classification of fuel type"
        tests:
          - not_null
          - accepted_values:
              values: ['Renewable', 'Nuclear', 'Fossil', 'Other', 'Unknown']
```

**Step 4: Run tests**

Run: `DBT_PROFILES_DIR=$(pwd)/profiles uv run dbt test`

Expected: All tests pass (note: some tests may filter null values naturally)

**Step 5: Commit**

```bash
git add tests/ models/staging/schema.yml models/intermediate/schema.yml
git commit -m "test: add comprehensive data quality tests"
```

---

## Task 5: Update Documentation

**Files:**
- Modify: `README.md`
- Create: `models/intermediate/README.md`

**Step 1: Update main README**

Update `README.md` project structure section to include intermediate layer:

```markdown
## Project Structure

```
├── models/
│   ├── staging/       # Staging models with light cleaning
│   ├── intermediate/  # Business logic transformations
│   └── marts/         # Final aggregated models
├── macros/            # Reusable SQL macros
├── tests/             # Custom data quality tests
└── seeds/             # CSV seed files
```

## Stage 1 Complete

This stage includes:
- ✅ Improved staging model with data quality scoring
- ✅ Fuel classification macro
- ✅ Intermediate model with enriched attributes
- ✅ Comprehensive test suite (15+ tests)
- ✅ Full documentation
```

**Step 2: Create intermediate layer README**

Create `models/intermediate/README.md`:

```markdown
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
```

**Step 3: Verify project compiles**

Run: `DBT_PROFILES_DIR=$(pwd)/profiles uv run dbt compile`

Expected: All models compile successfully

**Step 4: Run full test suite**

Run: `DBT_PROFILES_DIR=$(pwd)/profiles uv run dbt test`

Expected: All tests pass

**Step 5: Commit documentation**

```bash
git add README.md models/intermediate/README.md
git commit -m "docs: update documentation for Stage 1 completion"
```

---

## Verification Steps

After completing all tasks, verify Stage 1 is complete:

**Step 1: Verify all models run**

Run: `DBT_PROFILES_DIR=$(pwd)/profiles uv run dbt run`

Expected: All models run successfully

**Step 2: Verify all tests pass**

Run: `DBT_PROFILES_DIR=$(pwd)/profiles uv run dbt test --verbose`

Expected: 15+ tests pass

**Step 3: Generate documentation**

Run: `DBT_PROFILES_DIR=$(pwd)/profiles uv run dbt docs generate`

Expected: Documentation generates successfully

**Step 4: Check file structure**

Run: `find models macros tests -type f | grep -v __pycache__ | sort`

Expected output should include:
- `models/staging/stg_global_power_plants.sql`
- `models/staging/schema.yml`
- `models/intermediate/int_plants_enriched.sql`
- `models/intermediate/schema.yml`
- `macros/get_fuel_category.sql`
- `tests/data_quality.sql`

---

## Stage 1 Success Criteria

- [ ] Staging model includes data quality scoring
- [ ] Fuel classification macro created and working
- [ ] Intermediate model enriches data with business logic
- [ ] 15+ tests passing
- [ ] Documentation complete
- [ ] All models compile and run
- [ ] dbt docs generate successfully

## Next Steps

Once Stage 1 is verified complete, proceed to Stage 2: Core Analytics (unpivoting, window functions, metrics).

---

## References

- @superpowers:using-dbt-for-analytics-engineering - dbt model development
- @superpowers:test-driven-development - Writing tests first
- @dbt:adding-dbt-unit-test - Unit testing patterns
