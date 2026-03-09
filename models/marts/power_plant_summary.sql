with power_plants as (
    select * from {{ ref('stg_global_power_plants') }}
),

by_country as (
    select
        country_code,
        country_name,
        count(*) as plant_count,
        sum(capacity_mw) as total_capacity_mw,
        avg(capacity_mw) as avg_capacity_mw,
        count(distinct primary_fuel) as fuel_types_count
    from power_plants
    group by country_code, country_name
),

by_fuel as (
    select
        primary_fuel,
        count(*) as plant_count,
        sum(capacity_mw) as total_capacity_mw,
        avg(capacity_mw) as avg_capacity_mw,
        count(distinct country_code) as countries_count
    from power_plants
    group by primary_fuel
),

overall as (
    select
        count(*) as total_plants,
        sum(capacity_mw) as total_capacity_mw,
        count(distinct country_code) as total_countries,
        count(distinct primary_fuel) as total_fuel_types
    from power_plants
)

select * from by_country
order by total_capacity_mw desc
