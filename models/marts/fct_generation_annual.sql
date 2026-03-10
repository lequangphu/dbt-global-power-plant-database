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
