-- Test for reasonable commissioning year range
{% test valid_commissioning_year(model, column_name) %}

    select * from {{ model }}
    where {{ column_name }} < 1900 or {{ column_name }} > extract(year from current_date)

{% endtest %}

-- Test for valid latitude range
{% test valid_latitude(model, column_name) %}

    select * from {{ model }}
    where {{ column_name }} < -90 or {{ column_name }} > 90

{% endtest %}

-- Test for valid longitude range
{% test valid_longitude(model, column_name) %}

    select * from {{ model }}
    where {{ column_name }} < -180 or {{ column_name }} > 180

{% endtest %}

-- Test for positive capacity
{% test positive_capacity(model, column_name) %}

    select * from {{ model }}
    where {{ column_name }} <= 0

{% endtest %}
