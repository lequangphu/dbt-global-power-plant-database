{% macro get_fuel_category(fuel_column) %}

    case
        -- Renewable sources
        when {{ fuel_column }} in ('Hydro', 'Solar', 'Wind', 'Geothermal', 'Biomass', 'Wave and Tidal', 'Storage')
            then 'Renewable'
        -- Nuclear (low carbon but not renewable)
        when {{ fuel_column }} = 'Nuclear'
            then 'Nuclear'
        -- Fossil fuels
        when {{ fuel_column }} in ('Coal', 'Gas', 'Oil', 'Petcoke', 'Cogeneration')
            then 'Fossil'
        -- Other/Unknown
        when {{ fuel_column }} in ('Other', 'Waste')
            then 'Other'
        else 'Unknown'
    end

{% endmacro %}
