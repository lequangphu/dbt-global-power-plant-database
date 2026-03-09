with generation as (
    select * from {{ ref('int_generation_unpivoted') }}
),

plants as (
    select * from {{ ref('int_plants_enriched') }}
),

joined as (
    select
        g.power_plant_id,
        g.report_year,
        g.generation_gwh,
        g.data_source_type,
        -- Location
        p.country_code,
        p.country_name,
        -- Plant attributes
        p.capacity_mw,
        p.primary_fuel,
        p.fuel_category,
        p.commissioning_year,
        -- Capacity utilization: generation / (capacity × 8760 hours)
        -- Convert GWh to MWh: multiply by 1000
        (g.generation_gwh * 1000.0) / nullif(p.capacity_mw * 8760.0, 0) * 100 as capacity_utilization_pct,
        -- CO2 emissions using macro
        {{ calculate_co2_emissions('g.generation_gwh', 'p.primary_fuel') }} as co2_emissions_tonnes
    from generation g
    join plants p on g.power_plant_id = p.power_plant_id
),

with_lag as (
    select
        *,
        -- Year-over-year change in generation (window function)
        lag(generation_gwh, 1) over (
            partition by power_plant_id order by report_year
        ) as generation_gwh_prev_year,
        -- Year-over-year change in capacity utilization
        lag(capacity_utilization_pct, 1) over (
            partition by power_plant_id order by report_year
        ) as capacity_utilization_pct_prev_year
    from joined
),

final as (
    select
        *,
        -- Calculate YoY growth
        case
            when generation_gwh_prev_year is not null and generation_gwh_prev_year > 0
            then ((generation_gwh - generation_gwh_prev_year) / generation_gwh_prev_year) * 100
            else null
        end as generation_yoy_growth_pct,
        -- Calculate utilization change
        case
            when capacity_utilization_pct_prev_year is not null
            then capacity_utilization_pct - capacity_utilization_pct_prev_year
            else null
        end as capacity_utilization_yoy_change_pct
    from with_lag
)

select * from final
