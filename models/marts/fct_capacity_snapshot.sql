{{ config(
    materialized='incremental',
    incremental_strategy='delete+insert',
    unique_key='power_plant_id'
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
