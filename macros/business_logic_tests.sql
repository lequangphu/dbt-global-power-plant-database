-- Test: Year-over-year growth should be reasonable (< 500%)
{% test generation_trend_plausible(model, column_name, year_column, generation_column, yoy_column) %}

    select *
    from {{ model }}
    where
        -- Flag implausible growth (> 500% increase)
        {{ yoy_column }} > 500
        -- But allow for new plants (previous year was null)
        and {{ generation_column }} is not null

{% endtest %}

-- Test: Renewable share should be between 0-100%
{% test renewable_share_valid(model, column_name, capacity_column, renewable_column, share_column) %}

    select *
    from {{ model }}
    where
        -- Share should be valid
        not ({{ share_column }} between 0 and 100)
        -- Unless there's no capacity (edge case)
        and {{ capacity_column }} > 0
        -- And share is not null
        and {{ share_column }} is not null

{% endtest %}

-- Test: CO2 emissions should be zero or positive
{% test co2_emissions_valid(model, column_name, emissions_column, fuel_column) %}

    select *
    from {{ model }}
    where
        {{ emissions_column }} < 0
        -- Allow for NULL
        and {{ emissions_column }} is not null

{% endtest %}
