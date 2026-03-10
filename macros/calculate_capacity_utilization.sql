{% macro calculate_capacity_utilization(generation_column, capacity_column) %}

    -- Capacity utilization % = (generation in MWh / (capacity in MW × 8760 hours)) × 100
    -- Assumes generation is in GWh, so multiply by 1000 to convert to MWh
    {{ safe_divide(
        (generation_column * 1000.0),
        (capacity_column * 8760.0)
    ) }} * 100.0

{% endmacro %}

{% macro safe_divide(numerator, denominator) -%}
    case
        when {{ denominator }} = 0 or {{ denominator }} is null
        then null
        else {{ numerator }} / {{ denominator }}
    end
{%- endmacro %}
