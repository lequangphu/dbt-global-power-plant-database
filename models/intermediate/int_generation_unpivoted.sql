with source as (
    select * from {{ ref('int_plants_enriched') }}
),

reported_unpivot as (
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

    union all

    select
        power_plant_id,
        2015 as report_year,
        'reported' as data_source_type,
        generation_gwh_2015 as generation_gwh
    from source
    where generation_gwh_2015 is not null

    union all

    select
        power_plant_id,
        2016 as report_year,
        'reported' as data_source_type,
        generation_gwh_2016 as generation_gwh
    from source
    where generation_gwh_2016 is not null

    union all

    select
        power_plant_id,
        2017 as report_year,
        'reported' as data_source_type,
        generation_gwh_2017 as generation_gwh
    from source
    where generation_gwh_2017 is not null

    union all

    select
        power_plant_id,
        2018 as report_year,
        'reported' as data_source_type,
        generation_gwh_2018 as generation_gwh
    from source
    where generation_gwh_2018 is not null

    union all

    select
        power_plant_id,
        2019 as report_year,
        'reported' as data_source_type,
        generation_gwh_2019 as generation_gwh
    from source
    where generation_gwh_2019 is not null
),

estimated_unpivot as (
    select
        power_plant_id,
        2013 as report_year,
        'estimated' as data_source_type,
        estimated_generation_gwh_2013 as generation_gwh
    from source
    where estimated_generation_gwh_2013 is not null

    union all

    select
        power_plant_id,
        2014 as report_year,
        'estimated' as data_source_type,
        estimated_generation_gwh_2014 as generation_gwh
    from source
    where estimated_generation_gwh_2014 is not null

    union all

    select
        power_plant_id,
        2015 as report_year,
        'estimated' as data_source_type,
        estimated_generation_gwh_2015 as generation_gwh
    from source
    where estimated_generation_gwh_2015 is not null

    union all

    select
        power_plant_id,
        2016 as report_year,
        'estimated' as data_source_type,
        estimated_generation_gwh_2016 as generation_gwh
    from source
    where estimated_generation_gwh_2016 is not null

    union all

    select
        power_plant_id,
        2017 as report_year,
        'estimated' as data_source_type,
        estimated_generation_gwh_2017 as generation_gwh
    from source
    where estimated_generation_gwh_2017 is not null
),

combined as (
    select * from reported_unpivot
    union all
    select * from estimated_unpivot
)

select * from combined
