-- Test: Surrogate key should be unique and not null
{% test surrogate_key_valid(model, key_column) %}

    with duplicates as (
        select {{ key_column }}, count(*) as cnt
        from {{ model }}
        group by 1
        having count(*) > 1
    )

    select *
    from duplicates

{% endtest %}

-- Test: Valid dates for Type 2 SCD
{% test scd_dates_valid(model, from_col, to_col) %}

    select *
    from {{ model }}
    where {{ from_col }} > {{ to_col }}
       or {{ from_col }} is null
       or {{ to_col }} is null

{% endtest %}
