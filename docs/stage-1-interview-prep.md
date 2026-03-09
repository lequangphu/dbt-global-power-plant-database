# Stage 1 dbt Interview Preparation Guide

## Project Overview

**Project:** Global Power Plant Database Analytics Platform - Stage 1 Foundation
**Technology:** dbt (PostgreSQL), SQL, Jinja macros
**Goal:** Build foundation layer with staging models, intermediate transformations, fuel classification, and comprehensive testing

---

## Your Project Stats (Memorize These)

```
Dataset: Global Power Plant Database
- 34,936 power plants across 167 countries
- 15 fuel types, 71.4% renewable (mostly hydro)
- 4 fuel categories: Renewable, Fossil, Nuclear, Other
- Average plant capacity: 163 MW
- Data quality: ~50% perfect scores (100%), ~50% good scores (86%)
- 15 dbt tests (14 passing, 1 identifying edge cases)
```

---

## Part 1: Understanding Your Architecture

### The "Why" Behind Your Architecture

**Q: Tell me about your project structure.**

**Answer:**
"I follow dbt's recommended layered architecture:

- **Staging layer**: Light cleaning, renaming, type casting - keeps raw data structure intact
- **Intermediate layer**: Business logic, reusable transformations - fuel classification, plant age
- **Mart layer** (future): Business-ready aggregates for BI consumption

This separation makes testing easier and ensures changes downstream don't break upstream logic."

### Layer Responsibilities

| Layer | Purpose | Examples |
|-------|---------|----------|
| Staging | Light cleaning, type casting, renaming | `stg_global_power_plants.sql` |
| Intermediate | Business logic, reusable transformations | `int_plants_enriched.sql` |
| Marts | Final aggregates for BI consumption | (future) |

---

## Part 2: Your Specific Technical Decisions

### Data Quality Scoring in Staging

**Q: Why did you add data quality scoring in staging?**

**Answer:**
"I added data quality scoring because the source data has many null values. By scoring each record (0-100% based on 7 critical fields), I can:

1. **Filter out low-quality records** in downstream models
2. **Monitor data health** over time
3. **Alert if data quality degrades**

The scoring happens early (staging) so all downstream models benefit from clean data."

**Key Implementation Details:**
- 7 critical fields scored: country, gppd_idnr, capacity_mw, latitude, longitude, primary_fuel, commissioning_year
- Two CTEs: `quality_flags` (counts non-null fields) → `quality_score` (calculates percentage)
- Float casting for precision: `fields_present_count::float / 7.0 * 100`

**Q: Why these 7 fields for data quality scoring?**

**Answer:**
"These fields are critical for power plant analytics:

- **Identifiers**: country, gppd_idnr - can't analyze without knowing what/where
- **Capacity**: capacity_mw - core metric for all analysis
- **Location**: latitude, longitude - needed for geographic analysis
- **Fuel**: primary_fuel - determines what type of plant it is
- **Age**: commissioning_year - needed for lifecycle analysis

Missing any of these significantly limits what insights you can derive."

### Fuel Classification Macro

**Q: Why use a macro for fuel classification instead of a CASE statement in each model?**

**Answer:**
"Macros in dbt are reusable - I define logic once and use it everywhere. Benefits:

1. **DRY principle** - single source of truth for fuel categories
2. **Easy to update** - if we add a new fuel type, I change it in one place
3. **Testable** - can verify the macro works correctly before using in models
4. **Documentation** - the macro serves as living documentation of the categorization logic"

**Fuel Categories:**
- **Renewable**: Hydro, Solar, Wind, Geothermal, Biomass, Wave and Tidal, Storage
- **Nuclear**: Nuclear (low-carbon but not renewable)
- **Fossil**: Coal, Gas, Oil, Petcoke, Cogeneration
- **Other**: Other, Waste
- **Unknown**: Catch-all for unmatched values

### Intermediate Model Design

**Q: What does your intermediate model add?**

**Answer:**
"The `int_plants_enriched` model adds derived attributes:

1. **fuel_category** - Uses the macro to classify fuels into 5 categories
2. **plant_age_years** - Calculated from commissioning year (null if no commissioning year)
3. **has_estimated_generation** - Boolean flag for whether generation data is estimated
4. **has_valid_capacity** - Boolean flag for capacity > 0

These columns prepare the data for downstream analytics - filtering renewables, analyzing aging infrastructure, identifying data quality issues."

---

## Part 3: Foundational dbt Concepts

### What is dbt?

**Q: What is dbt and why is it useful?**

**Answer:**
"dbt (data build tool) is a transformation framework for data warehouses. It lets teams write SQL SELECT statements and dbt handles:

- **Dependencies**: builds DAG, runs models in correct order
- **Testing**: data quality tests run automatically
- **Documentation**: auto-generates docs from schema.yml files
- **Version control**: SQL is now code - can review, diff, rollback

It shifts analytics from ad-hoc queries to production-grade engineering."

### ref() vs source()

**Q: What's the difference between ref() and source()?**

**Answer:**
"`ref()` is for referencing other dbt models - dbt builds the dependency graph from these.
`source()` is for raw data tables - seeds, CSV imports, or external sources. Using `source()` lets dbt track lineage from raw data through to final marts, which is crucial for debugging."

**Usage:**
```sql
-- Referencing a model
select * from {{ ref('stg_global_power_plants') }}

-- Referencing a source
select * from {{ source('global_power_plant_database', 'global_power_plant_database') }}
```

### dbt Testing Framework

**Q: Explain dbt's testing framework.**

**Answer:**
"dbt has several test types:

1. **Generic tests**: not_null, unique, accepted_values - reusable across any column
2. **Custom generic tests**: I created valid_latitude, positive_capacity - domain-specific
3. **Data tests**: Standalone SQL that returns failing rows

Tests run automatically after every `dbt run`, catching data issues before they reach dashboards. I have 15 tests - 14 passing, 1 correctly identifying 2 historical plants with commissioning years before 1900."

**Your Tests:**
- Generic tests: unique, not_null, accepted_values
- Custom generic tests: valid_commissioning_year, valid_latitude, valid_longitude, positive_capacity

### Seeds vs Models

**Q: What's the difference between a seed and a model?**

**Answer:**
"**Seeds** are CSV files loaded directly into the warehouse - great for small reference data or when you can't connect to the source system.

**Models** are SQL transformations that build on sources or other models.

For this project, I seeded the power plant database CSV because it's a static public dataset. In production, I'd typically use a source connection instead."

---

## Part 4: Intermediate/Advanced dbt Concepts

### CTE Chaining

**Q: What's CTE chaining and why is it important?**

**Answer:**
"CTE chaining (Common Table Expressions) is how dbt compiles models. Each CTE becomes a subquery, and dbt chains them together. Important because:

1. **Readability**: Each CTE has a clear purpose (quality_flags → quality_score → casted)
2. **Debugging**: Can inspect intermediate results
3. **Performance**: Postgres optimizer can flatten simple CTEs for better performance

In my staging model, I use 4 CTEs: source → quality_flags → quality_score → casted"

### Handling Data Quality Issues

**Q: How do you handle data quality issues?**

**Answer:**
"My approach has multiple layers:

1. **Prevention**: Type casting in staging (latitude::numeric) ensures clean types
2. **Detection**: Custom tests catch invalid coordinates, commissioning years
3. **Scoring**: data_quality_score lets me filter low-quality records downstream
4. **Monitoring**: Tests run automatically - fail fast on bad data

The 2 failing tests for historical plants (1896, 1899) are actually good - they show the tests work and force a conversation about how to handle edge cases."

### Type Casting in Postgres

**Q: Why did you use ::numeric instead of try_cast?**

**Answer:**
"I initially tried `try_cast()` which is a newer SQL standard, but Postgres doesn't support it natively. I switched to Postgres's native casting operator `::` (e.g., `latitude::numeric`). This works because the CSV seed data is already in the correct format, so standard casting is sufficient.

If the data had more inconsistencies, I would have needed to build a more robust error-handling approach."

---

## Part 5: Walk Through Your Code

### Staging Model CTEs

**Q: Walk me through your staging model CTEs.**

**Answer:**
"My staging model has 4 CTEs:

1. **source**: Raw data from the seed file using `{{ ref('global_power_plant_database') }}`

2. **quality_flags**: Counts how many of 7 critical fields are non-null for each row using CASE statements. This identifies incomplete records upfront.

3. **quality_score**: Converts the count to a percentage. I cast to float first to avoid integer division - `fields_present_count::float / 7.0 * 100`.

4. **casted**: Type casting and renaming. I use `::numeric` and `::integer` syntax for type safety. Also renames columns for clarity (e.g., gppd_idnr → power_plant_id).

The result is a clean, typed dataset with built-in quality metrics."

### Intermediate Model Logic

**Q: Explain your intermediate model logic.**

**Answer:**
"The `int_plants_enriched` model has 2 CTEs:

1. **plants**: Simply selects from the staging model using `{{ ref('stg_global_power_plants') }}`

2. **enriched**: Adds 4 derived columns using `select *` to preserve all original columns:

   - **fuel_category**: Calls the macro `{{ get_fuel_category('primary_fuel') }}`
   - **plant_age_years**: Uses `extract(year from current_date) - commissioning_year` with null handling
   - **has_estimated_generation**: Checks if `generation_data_source` is null
   - **has_valid_capacity**: Checks if `capacity_mw > 0`

This pattern - keeping all columns while adding derived ones - is common in intermediate layers to give downstream models maximum flexibility."

---

## Part 6: Common Interview Questions

### Warm-up Questions

1. **What was your goal with Stage 1?**
   - Build foundation with data quality scoring, fuel classification, and comprehensive testing
   - Establish patterns for future stages (intermediate layer, macros, testing)

2. **How does dbt fit into a modern data stack?**
   - Transformation layer between data ingestion (Fivetran, Airbyte) and consumption (BI tools)
   - Enables analytics engineering as a discipline

3. **What's a model? What's a seed?**
   - Model: SQL transformation that builds on sources or other models
   - Seed: CSV file loaded directly into warehouse

### Technical Questions

1. **Explain the difference between staging and intermediate layers**
   - Staging: light cleaning, renaming, type casting
   - Intermediate: business logic, reusable transformations

2. **Why use macros? Give an example from your project**
   - Reusability, single source of truth, testability
   - Example: get_fuel_category macro used in int_plants_enriched

3. **How do you debug a failing dbt test?**
   - Run `dbt test --verbose` to see failing rows
   - Inspect compiled SQL in target/compiled/
   - Check model output with `dbt show`

4. **What happens when you run `dbt run`?**
   - dbt parses project, builds DAG
   - Runs models in dependency order
   - Creates/views/tables in warehouse
   - Outputs run results

### Behavioral Questions

1. **Tell me about a challenge you faced building this**
   - Postgres doesn't support try_cast - had to use native :: operator
   - Custom tests syntax - had to learn dbt's test macro format
   - Data quality decisions - how to handle historical plants with commissioning_year < 1900

2. **How did you decide what tests to write?**
   - Start with critical fields (not_null, unique)
   - Add domain-specific tests (valid_latitude, positive_capacity)
   - Use accepted_values for categorical data (fuel_category)

3. **What would you change if you had to rebuild this?**
   - Could add more data quality dimensions (completeness by column, validity ranges)
   - Could make fuel category threshold configurable
   - Could add more comprehensive documentation

### Advanced Questions

1. **How would you handle incremental data for power plants?**
   - Use dbt's incremental materialization
   - Filter on updated_at or use CDC from source
   - Consider slowly changing dimensions (SCD) for attributes

2. **What's your approach to version control with dbt?**
   - All models in git
   - Feature branches for development
   - Pull requests for review
   - Tag releases for production deployments

3. **How would you add a new fuel source tomorrow?**
   - Update get_fuel_category macro with new fuel type
   - Run tests to verify
   - Deploy updated model
   - Monitor downstream impacts

---

## Part 7: Key Terms to Know

### dbt Core Concepts

| Term | Definition |
|------|------------|
| Model | SQL SELECT statement that dbt runs as a transformation |
| Seed | CSV file loaded into the warehouse |
| Source | Raw data table (often from ingestion tool) |
| Test | Data quality assertion that runs automatically |
| Macro | Reusable Jinja/SQL snippet |
| Snapshot | Slowly changing dimension implementation |
| DAG | Directed Acyclic Graph - model dependency structure |
| Materialization | How dbt persists data (view, table, incremental) |
| ref() | Function to reference other models |
| source() | Function to reference raw data tables |

### SQL/Jinja Used in Project

| Concept | Example in Your Code |
|---------|---------------------|
| CTE (Common Table Expression) | `with source as (...), quality_flags as (...)` |
| CASE statement | `case when country is not null then 1 else 0 end` |
| Type casting | `latitude::numeric as latitude` |
| Null handling | `case when commissioning_year is not null then ... else null end` |
| Jinja macro | `{{ get_fuel_category('primary_fuel') }}` |
| Jinja ref | `{{ ref('stg_global_power_plants') }}` |

---

## Part 8: Your Project Files Reference

### File Structure

```
models/
├── staging/
│   ├── stg_global_power_plants.sql    # Data quality scoring, type casting
│   └── schema.yml                      # Source and model documentation
├── intermediate/
│   ├── int_plants_enriched.sql         # Fuel classification, plant age, quality flags
│   ├── schema.yml                      # Model documentation and tests
│   └── README.md                       # Intermediate layer documentation
└── marts/
    └── power_plant_summary.sql         # (existing) Final aggregate model

macros/
├── get_fuel_category.sql               # Fuel classification macro
├── generic_tests.sql                   # Custom test definitions
└── README.md                           # Macro documentation

seeds/
└── global_power_plant_database.csv     # Source data (34,936 plants)

tests/
└── (tests defined in macros/generic_tests.sql)
```

### What Each File Does

| File | Purpose | Key Content |
|------|---------|-------------|
| `stg_global_power_plants.sql` | Staging layer | Data quality scoring, type casting, renaming |
| `int_plants_enriched.sql` | Intermediate layer | Fuel category, plant age, quality flags |
| `get_fuel_category.sql` | Macro | Classifies fuels into 5 categories |
| `generic_tests.sql` | Custom tests | valid_latitude, positive_capacity, etc. |
| `schema.yml` files | Documentation + tests | Column descriptions, test definitions |

---

## Part 9: Practice Quiz Questions

### Multiple Choice

1. What is the primary purpose of the staging layer?
   - A) Business logic transformations
   - B) Light cleaning, renaming, type casting
   - C) Final aggregates for BI
   - D) Macro definitions

2. Which function is used to reference other dbt models?
   - A) source()
   - B) ref()
   - C) config()
   - D) var()

3. What does CTE stand for?
   - A) Common Table Expression
   - B) Column Type Expression
   - C) Complex Transformation Engine
   - D) Computed Table Element

4. How many critical fields are scored in the data quality calculation?
   - A) 5
   - B) 7
   - C) 10
   - D) 15

5. What is the result of fuel category classification for "Hydro"?
   - A) Fossil
   - B) Nuclear
   - C) Renewable
   - D) Other

### Short Answer

1. Why are macros useful in dbt?
2. What is the difference between a seed and a model?
3. How do you handle data quality issues in your pipeline?
4. Why is data quality scoring done in the staging layer?
5. What does the `::` operator do in Postgres?

### Scenario Questions

1. You discover 100 new power plants need to be added. Walk me through the process.
2. A stakeaker wants to add "Hydrogen" as a new fuel type. What do you change?
3. Tests are failing for valid_latitude. How do you debug?
4. You need to filter out all plants with data_quality_score < 80. How?

---

## Part 10: Final Preparation Checklist

Before your interview, ensure you can:

- [ ] Explain every file in models/, macros/, and tests/
- [ ] Draw the DAG on a whiteboard
- [ ] Explain what each test does and why it matters
- [ ] Discuss why you used Postgres-style casting (::) instead of try_cast
- [ ] Walk through what happens when you run `dbt run`
- [ ] Answer all questions in this guide out loud
- [ ] Explain your data quality scoring approach
- [ ] Describe your fuel classification logic
- [ ] Discuss the 2 failing tests and how you'd handle them

---

## Quick Reference: Key Numbers

- **34,936** power plants
- **167** countries
- **15** fuel types
- **4** fuel categories (Renewable, Fossil, Nuclear, Other)
- **163 MW** average capacity
- **7** critical fields for data quality
- **15** dbt tests (14 passing)
- **3** CTEs in staging model (source, quality_flags, quality_score, casted)

---

## Tips for Success

1. **Connect to business value**: Every technical decision should tie back to better analytics or data quality
2. **Be honest about trade-offs**: Acknowledge what you'd improve with more time
3. **Show curiosity**: Ask clarifying questions if unsure what the interviewer wants
4. **Use your project**: Illustrate concepts with examples from your code
5. **Practice out loud**: Saying it helps solidify understanding more than reading

Good luck!
