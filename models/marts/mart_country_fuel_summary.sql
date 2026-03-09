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
