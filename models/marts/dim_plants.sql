with plants as (
    select * from {{ ref('int_plants_enriched') }}
),

with_surrogate_key as (
    select
        -- Surrogate key: hash of natural key for stability
        md5(power_plant_id::text) as plant_key,
        -- Natural key for reference
        power_plant_id,
        -- Attributes
        power_plant_name,
        country_code,
        country_name,
        latitude,
        longitude,
        capacity_mw,
        primary_fuel,
        fuel_category,
        commissioning_year,
        plant_age_years,
        owner,
        geolocation_source,
        data_source,
        url,
        -- Metadata
        current_timestamp as loaded_at,
        current_timestamp as valid_from,
        cast('9999-12-31' as timestamp) as valid_to
    from plants
)

select * from with_surrogate_key
