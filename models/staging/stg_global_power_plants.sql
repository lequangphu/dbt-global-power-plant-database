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
