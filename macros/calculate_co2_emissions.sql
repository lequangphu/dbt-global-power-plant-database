{% macro calculate_co2_emissions(generation_column, fuel_column) %}

    -- CO2 emissions (tonnes) = generation (MWh) × emission factor (tCO2/MWh)
    (
        {{ generation_column }} *
        case
            when {{ fuel_column }} = 'Coal' then 0.82
            when {{ fuel_column }} = 'Oil' then 0.65
            when {{ fuel_column }} = 'Gas' then 0.35
            when {{ fuel_column }} = 'Petcoke' then 0.90
            when {{ fuel_column }} = 'Nuclear' then 0.012
            when {{ fuel_column }} = 'Biomass' then 0.0
            when {{ fuel_column }} = 'Waste' then 0.15
            when {{ fuel_column }} = 'Geothermal' then 0.03
            when {{ fuel_column }} = 'Hydro' then 0.01
            when {{ fuel_column }} = 'Solar' then 0.02
            when {{ fuel_column }} = 'Wind' then 0.02
            when {{ fuel_column }} = 'Wave and Tidal' then 0.02
            when {{ fuel_column }} = 'Storage' then 0.0
            when {{ fuel_column }} = 'Cogeneration' then 0.45
            when {{ fuel_column }} = 'Other' then 0.30
            else 0.0
        end
    )

{% endmacro %}
