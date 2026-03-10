-- Test: No duplicate plant-year combinations in fact table
{% test unique_plant_year(model, plant_column, year_column) %}

    with duplicates as (
        select
            {{ plant_column }},
            {{ year_column }},
            count(*) as record_count
        from {{ model }}
        group by 1, 2
        having count(*) > 1
    )

    select *
    from duplicates

{% endtest %}

-- Test: Foreign key should not be null
{% test foreign_key_not_null(model, fk_column) %}

    select *
    from {{ model }}
    where {{ fk_column }} is null

{% endtest %}

-- Test: Measures should be non-negative where applicable
{% test measure_non_negative(model, measure_column) %}

    select *
    from {{ model }}
    where {{ measure_column }} < 0
      and {{ measure_column }} is not null

{% endtest %}
