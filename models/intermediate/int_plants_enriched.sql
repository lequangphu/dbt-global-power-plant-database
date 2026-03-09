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
