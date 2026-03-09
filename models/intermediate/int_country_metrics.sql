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
