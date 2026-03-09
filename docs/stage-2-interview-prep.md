# Stage 2 dbt Interview Preparation Guide

## Project Overview

**Project:** Global Power Plant Database Analytics Platform - Stage 2 Core Analytics
**Technology:** dbt (PostgreSQL), SQL, Jinja macros, Window Functions
**Goal:** Build analytics foundation with unpivoted time-series data, window functions for YoY analysis, CO2 emissions calculations, and country-level aggregates

---

## Your Project Stats (Memorize These)

```
Stage 2 Transformations:
- ~29,000 plants → ~170,000 plant-year records (unpivot)
- 7 years of generation data (2013-2019) converted from wide to tall
- 3 window function patterns (LAG for YoY, ROW_NUMBER for rankings)
- CO2 emissions calculated for all generation records
- Country-level aggregates: renewable share, carbon intensity
- 36+ dbt tests (including 3 custom business logic tests)
- 4 new macros including CO2 emissions calculation
```

---

## Part 1: Understanding Your Architecture

### The "Why" Behind Stage 2 Architecture

**Q: Tell me about what you built in Stage 2.**

**Answer:**
"Stage 2 focuses on core analytics capabilities:

1. **Unpivoting generation data**: Transformed wide format (generation_gwh_2013, generation_gwh_2014...) to tall format (one row per plant-year). This enables proper time-series analysis.

2. **Window functions**: Used LAG() for year-over-year growth calculations and ROW_NUMBER() for ranking fuels within countries.

3. **CO2 emissions macro**: Reusable calculation using fuel-specific emission factors from IPCC guidelines.

4. **Mart layer**: Created country-level aggregates for BI consumption with metrics like renewable share and carbon intensity.

This transforms the dataset from static records into an analytics-ready time-series."

### Stage 2 Data Flow

```
stg_global_power_plants (Stage 1)
    ↓
int_plants_enriched (Stage 1)
    ↓
int_generation_unpivoted ← NEW: Wide to tall transformation
    ↓
int_annual_plant_metrics ← NEW: Window functions, CO2, utilization
    ↓
int_country_metrics ← NEW: Aggregates with rankings
    ↓
mart_country_fuel_summary ← NEW: BI-ready country metrics
```

---

## Part 2: Your Specific Technical Decisions

### Data Unpivoting (Wide to Tall)

**Q: Why unpivot the generation data from wide to tall format?**

**Answer:**
" Wide format stores years as columns (generation_gwh_2013, generation_gwh_2014...) which works for storage but breaks analysis. Tall format (one row per plant-year) enables:

1. **Time-series analysis**: Can now use window functions, calculate trends, and compare years
2. **Proper fact table design**: Follows dimensional modeling best practices
3. **Flexible filtering**: Can easily filter by year without changing SQL
4. **Aggregation**: Simpler to aggregate across years or plants

The trade-off is more rows (~170k vs ~29k), but modern databases handle this efficiently and the analytical benefits far outweigh the storage cost."

**Implementation Pattern:**
```sql
-- For each year, create a row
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
-- ... repeat for all years
```

**Q: Why UNION ALL instead of UNION?**

**Answer:**
"UNION ALL preserves all rows including duplicates and is faster because it doesn't check for duplicates. In this case:
1. Each row is unique by definition (different years)
2. No need for duplicate-checking overhead
3. Explicit about intent - we want all data

UNION would add unnecessary processing and could accidentally remove legitimate data if there were edge cases."

### Window Functions for Time-Series Analysis

**Q: How did you use window functions for YoY analysis?**

**Answer:**
"I used LAG() to access previous year values within the same plant:

```sql
lag(generation_gwh, 1) over (
    partition by power_plant_id
    order by report_year
) as generation_gwh_prev_year
```

This calculates YoY growth:
```sql
case
    when generation_gwh_prev_year is not null
    then ((generation_gwh - generation_gwh_prev_year)
          / generation_gwh_prev_year) * 100
    else null
end as generation_yoy_growth_pct
```

The PARTITION BY ensures we calculate within each plant, not across all plants. ORDER BY guarantees chronological order."

★ Insight ─────────────────────────────────────
**Window Functions vs. Self-Joins:**
- Window functions are more readable and often faster for time-series
- Self-joins would require duplicating the table and complex join conditions
- LAG() handles the first year automatically (returns NULL)
- PARTITION BY is crucial - without it, you'd compare across different plants
─────────────────────────────────────────────────

### CO2 Emissions Macro Design

**Q: How did you design the CO2 emissions calculation?**

**Answer:**
"Created a reusable macro that calculates emissions based on fuel type:

```sql
{{ calculate_co2_emissions('generation_gwh', 'primary_fuel') }}
```

The macro uses fuel-specific emission factors (tCO2/MWh):
- Coal: 0.82 | Oil: 0.65 | Gas: 0.35
- Nuclear: 0.012 | Renewables: ~0.02
- Biomass: 0.0 (carbon neutral by definition)

This macro is reusable across any model with generation data - used in both plant-level and country-level calculations."

**Q: Why use a macro instead of a CASE statement in each model?**

**Answer:**
"Same reasons as Stage 1's fuel classification macro:
1. **Single source of truth**: Emission factors defined once
2. **Easy to update**: If IPCC updates factors, change in one place
3. **Testable**: Can verify the calculation independently
4. **Documentation**: The macro serves as living documentation

Plus, it's used in multiple models (plant metrics, country metrics), so DRY principle applies."

### Capacity Utilization Calculation

**Q: How do you calculate capacity utilization?**

**Answer:**
"Capacity utilization measures how much of maximum possible generation a plant actually produces:

```sql
(generation_gwh * 1000) / (capacity_mw * 8760) * 100
```

Breaking this down:
- `generation_gwh * 1000`: Convert GWh to MWh for consistent units
- `capacity_mw * 8760`: Maximum possible MWh per year (capacity × hours in year)
- Multiply by 100: Convert to percentage

This tells us if a plant is running near capacity (baseload) or intermittently (peaker/renewables)."

### Mart Layer Design

**Q: What's in your mart and why is it separate from intermediate models?**

**Answer:**
"The `mart_country_fuel_summary` is BI-ready with:
- Total capacity and generation per country-year
- Renewable share (% of capacity and generation)
- Carbon intensity (tCO2 per GWh)
- Number of fuel types

Separating marts from intermediate models follows the **consumption layer** pattern:
- **Intermediate**: Reusable, detailed, technical metrics
- **Mart**: Denormalized, aggregated, business-friendly

This allows BI tools to query a simple table without complex joins, while intermediate models can be reused for other purposes."

---

## Part 3: Advanced dbt Concepts

### Materialization Choices

**Q: What materialization did you use and why?**

**Answer:**
"Views for all Stage 2 models. Reasons:

1. **Always fresh**: No need to refresh - queries always see latest data
2. **Small dataset**: 170k rows is trivial for modern databases
3. **Development speed**: Instant updates when modifying models
4. **Storage efficiency**: No duplicate data storage

Would switch to tables if:
- Queries were slow due to complex calculations
- Needed to snapshot point-in-time data
- Dataset grew significantly"

### Custom Test Development

**Q: Tell me about the custom tests you added.**

**Answer:**
"Added 3 business logic tests in `macros/business_logic_tests.sql`:

1. **generation_trend_plausible**: Flags YoY growth > 500%
   - Catches data quality issues (new plants with historical data)
   - Found 2,928 such rows - legitimate data quality finding

2. **renewable_share_valid**: Ensures renewable percentage is 0-100%
   - Edge case handling for zero capacity
   - Protects against calculation errors

3. **co2_emissions_valid**: Ensures emissions are non-negative
   - Sanity check for the CO2 macro

These test business rules, not just data quality - they catch 'impossible' data patterns that might indicate bugs."

**Q: One of your tests fails (2,928 rows). Is this a problem?**

**Answer:**
"No, it's working as designed. The `generation_trend_plausible` test correctly identifies plants with implausible YoY growth (>500%). This is a data quality finding, not a bug:

Possible causes:
- New plants with historical estimated data
- Data entry errors
- Mergers/acquisitions
- Unit changes

The test is doing its job - flagging data that needs investigation. In production, I'd:
1. Document these findings
2. Investigate root causes
3. Either fix source data or add business logic to handle edge cases"

### Test Arguments Configuration

**Q: I see you use the `arguments` property in tests. Why?**

**Answer:**
"dbt 1.x requires test arguments to be nested under the `arguments` property:

```yaml
tests:
  - generation_trend_plausible:
      arguments:
          year_column: report_year
          generation_column: generation_gwh
          yoy_column: generation_yoy_growth_pct
```

This is part of dbt's deprecation of top-level test arguments. The new format:
1. Makes the config more explicit
2. Separates test name from test parameters
3. Aligns with dbt's best practices

Without this structure, tests fail with cryptic errors about unexpected arguments."

---

## Part 4: Walk Through Your Code

### int_generation_unpivoted.sql

**Q: Walk me through the unpivoting model.**

**Answer:**
"The model has 3 CTEs:

1. **source**: References `int_plants_enriched` to get plant data with wide-format generation columns

2. **reported_unpivot**: Creates one row per plant-year for reported data (2013-2019):
   - Selects power_plant_id, year constant, 'reported' label, generation value
   - Filters null values with WHERE clause
   - UNION ALL to combine all years

3. **estimated_unpivot**: Same pattern for estimated generation data (2013-2017)

4. **combined**: UNION ALL of reported and estimated to create final tall dataset

Key patterns:
- UNION ALL instead of UNION (no duplicate checking needed)
- WHERE generation_gwh_XXXX is not null (skip empty years)
- Explicit data_source_type flag (reported vs estimated)"

### int_annual_plant_metrics.sql

**Q: Explain your plant metrics model.**

**Answer:**
"This model calculates plant-level metrics with 4 CTEs:

1. **generation**: References unpivoted generation data

2. **plants**: References enriched plant data (for attributes like fuel, capacity)

3. **joined**: Combines generation and plants, calculates:
   - Capacity utilization: (generation × 1000) / (capacity × 8760) × 100
   - CO2 emissions: Uses the calculate_co2_emissions macro
   - Includes country columns for downstream aggregation

4. **with_lag**: Adds window function calculations:
   ```sql
   lag(generation_gwh, 1) over (
       partition by power_plant_id
       order by report_year
   ) as generation_gwh_prev_year
   ```
   Gets previous year's value within each plant

5. **final**: Calculates YoY growth percentages:
   ```sql
   case
       when generation_gwh_prev_year is not null
       then ((generation_gwh - generation_gwh_prev_year)
             / generation_gwh_prev_year) * 100
       else null
   end as generation_yoy_growth_pct
   ```

This pattern - join → calculate → window functions → final aggregation - is common in time-series analytics."

### int_country_metrics.sql

**Q: Explain your country metrics model.**

**Answer:**
"This model aggregates to country-fuel-year level with 3 CTEs:

1. **metrics**: References plant-level metrics

2. **by_country_fuel_year**: Aggregates with GROUP BY:
   ```sql
   select
       country_code, country_name, fuel_category,
       primary_fuel, report_year,
       count(distinct power_plant_id) as plant_count,
       sum(capacity_mw) as total_capacity_mw,
       sum(generation_gwh) as total_generation_gwh,
       sum(co2_emissions_tonnes) as total_co2_emissions_tonnes,
       avg(capacity_utilization_pct) as avg_capacity_utilization_pct
   from metrics
   group by country_code, country_name, fuel_category,
            primary_fuel, report_year
   ```

3. **with_rank**: Adds two window functions:
   - **rank_by_capacity_in_country**: Ranks fuels by capacity within each country-year
   - **global_renewable_rank**: Ranks countries by renewable capacity globally

The ranking uses ROW_NUMBER() which assigns unique ranks even with ties."

### mart_country_fuel_summary.sql

**Q: What does your mart layer provide?**

**Answer:**
"The mart provides BI-ready country-level aggregates with 3 CTEs:

1. **country_metrics**: References country-fuel-year aggregates

2. **country_totals**: Aggregates across fuels to get country totals:
   ```sql
   select
       country_code, country_name, report_year,
       sum(total_capacity_mw) as country_total_capacity_mw,
       sum(total_generation_gwh) as country_total_generation_gwh,
       sum(case when fuel_category = 'Renewable'
           then total_capacity_mw else 0 end) as renewable_capacity_mw
   from country_metrics
   group by country_code, country_name, report_year
   ```

3. **joined**: Calculates derived metrics:
   - Renewable share %: (renewable / total) × 100
   - Carbon intensity: total_co2 / total_generation
   - Fuel types count

This mart answers business questions like:
- Which countries are most renewable?
- What's the carbon intensity of each country's grid?
- How is energy mix changing over time?"

---

## Part 5: Common Interview Questions

### Warm-up Questions

1. **What was your goal with Stage 2?**
   - Build time-series analytics capability
   - Enable year-over-year analysis
   - Create country-level metrics for BI consumption
   - Implement window functions and advanced SQL patterns

2. **How does Stage 2 differ from Stage 1?**
   - Stage 1: Foundation (staging, basic transformations, testing)
   - Stage 2: Analytics (time-series, window functions, marts, business logic tests)

3. **What's the value of unpivoting data?**
   - Enables time-series analysis
   - Proper dimensional modeling
   - Flexible filtering and aggregation
   - Window function support

### Technical Questions

1. **Explain PARTITION BY vs. GROUP BY**
   - GROUP BY: Reduces rows, one result per group
   - PARTITION BY: Keeps all rows, calculates within each group
   - Window functions use PARTITION BY to calculate without aggregating

2. **What's the difference between LAG() and LEAD()?**
   - LAG(): Accesses previous row's value
   - LEAD(): Accesses next row's value
   - Both use ORDER BY to determine "previous" and "next"

3. **How do you handle NULL values in window functions?**
   - LAG() returns NULL for first row (no previous value)
   - Use COALESCE or CASE to handle NULL in calculations
   - Example: `case when prev_year is not null then ... else null end`

4. **Why use ROW_NUMBER() instead of RANK()?**
   - ROW_NUMBER(): Unique ranks (1, 2, 3, 4...) even with ties
   - RANK(): Ties get same rank, skips numbers (1, 2, 2, 4...)
   - For fuel dominance ranking, wanted clear ordering without ties

5. **What's a fact table?**
   - Transactional data in dimensional modeling
   - Our unpivoted generation data is a fact table
   - Contains measurements (generation, emissions) linked to dimensions

### Behavioral Questions

1. **Tell me about a challenge you faced in Stage 2**
   - Custom test macros needed specific signature (column_name parameter)
   - Test arguments must be nested under 'arguments' property in dbt 1.x
   - Generation trend test found 2,928 implausible rows - had to decide if this was a bug or feature

2. **How did you decide what metrics to calculate?**
   - Business relevance: renewable share, carbon intensity are key energy transition metrics
   - Analytical value: YoY growth enables trend analysis
   - Reusability: metrics used in both plant and country levels

3. **What would you change if you had to rebuild this?**
   - Could add more granular time periods (monthly, quarterly)
   - Could add capacity factor ranges for plant classification
   - Could implement incremental loading for large-scale deployments

### Advanced Questions

1. **How would you handle monthly data instead of yearly?**
   - Unpivot would have 12× more rows (still manageable)
   - Would need to handle seasonality in metrics
   - Could add rolling averages for smoother trends

2. **What's your approach to testing window function calculations?**
   - Visual inspection with dbt show for known plants
   - Edge case testing: first year (NULL), single-year plants
   - Business logic tests for implausible values

3. **How would you add a new metric like "capacity factor"?**
   - Capacity factor is similar to utilization
   - Add to int_annual_plant_metrics calculation CTE
   - Document in schema.yml
   - Add tests for reasonable ranges (0-100%)

---

## Part 6: Key Terms to Know

### Window Functions

| Term | Definition | Example |
|------|------------|---------|
| LAG() | Access previous row's value | `lag(generation, 1) over (order by year)` |
| LEAD() | Access next row's value | `lead(generation, 1) over (order by year)` |
| ROW_NUMBER() | Unique rank (1, 2, 3...) | `row_number() over (partition by country order by capacity desc)` |
| RANK() | Rank with ties (1, 2, 2, 4...) | `rank() over (order by generation)` |
| PARTITION BY | Calculate within groups | `partition by plant_id` |
| ORDER BY | Define order for window | `order by report_year` |

### dbt Concepts (Stage 2)

| Term | Definition |
|------|------------|
| Fact Table | Transactional/time-series data in dimensional modeling |
| Mart Layer | BI-ready aggregates, denormalized for consumption |
| Unpivoting | Wide → tall transformation for time-series |
| UNION ALL | Combine result sets without duplicate removal |
| Custom Test | User-defined test macro for business logic |
| Materialization | How dbt persists data (view, table, incremental) |

### SQL Patterns Used

| Pattern | Purpose |
|---------|---------|
| Wide to Tall | Enable time-series analysis |
| Window Functions | Calculate across rows without aggregating |
| CASE WHEN | Conditional logic in SQL |
| COALESCE | Return first non-null value |
| NULLIF | Return NULL if two values are equal |

---

## Part 7: Practice Quiz Questions

### Multiple Choice

1. What does PARTITION BY do in window functions?
   - A) Removes duplicate rows
   - B) Calculates within groups without reducing rows
   - C) Orders the result set
   - D) Aggregates data

2. What's the primary benefit of unpivoting wide-format data?
   - A) Reduces storage
   - B) Enables time-series analysis
   - C) Simplifies queries
   - D) Removes duplicates

3. Which function accesses the previous row's value?
   - A) LEAD()
   - B) LAG()
   - C) ROW_NUMBER()
   - D) RANK()

4. What's the difference between UNION and UNION ALL?
   - A) UNION ALL is faster
   - B) UNION removes duplicates
   - C) UNION ALL removes duplicates
   - D) No difference

5. What materialization is used for Stage 2 models?
   - A) Table
   - B) Incremental
   - C) View
   - D) Ephemeral

### Short Answer

1. Why use window functions instead of self-joins for time-series?
2. What's the purpose of the mart layer?
3. How do you calculate year-over-year growth?
4. Why is capacity utilization useful?
5. What does the CO2 emissions macro do?

### Scenario Questions

1. You need to add monthly generation data. What changes?
2. A stakeholder wants "top 10 countries by renewable capacity". How?
3. How would you add a "carbon efficiency" metric?
4. Tests show 500 new implausible YoY growth values. How do you investigate?

---

## Part 8: Final Preparation Checklist

Before your interview, ensure you can:

- [ ] Explain the unpivoting pattern and why it matters
- [ ] Describe LAG() and PARTITION BY with examples
- [ ] Walk through all 4 Stage 2 models' CTEs
- [ ] Explain capacity utilization calculation
- [ ] Discuss CO2 emissions macro design choices
- [ ] Describe the mart layer and its purpose
- [ ] Explain why generation_trend_plausible test "fails"
- [ ] Draw the Stage 2 DAG on a whiteboard
- [ ] Discuss UNION ALL vs UNION trade-offs
- [ ] Answer all questions in this guide out loud

---

## Quick Reference: Key Numbers

- **~170,000** plant-year records (from unpivoting)
- **7** years of data (2013-2019)
- **3** window function patterns used
- **36+** dbt tests total
- **3** custom business logic tests
- **4** new models (intermediate + mart)
- **2,928** implausible YoY growth rows (flagged by test)

---

## Tips for Success

1. **Connect to business value**: Every technical decision enables better analytics
2. **Be honest about trade-offs**: Acknowledge what you'd improve
3. **Show your reasoning**: Explain the "why" not just the "what"
4. **Use specific examples**: Reference your actual code
5. **Practice the walkthrough**: Being able to trace data flow builds credibility

Good luck!
