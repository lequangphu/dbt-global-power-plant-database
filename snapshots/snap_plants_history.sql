{% snapshot snap_plants_history %}

{{
    config(
      target_schema='snapshots',
      unique_key='power_plant_id',
      strategy='timestamp',
      updated_at='valid_from',
      snapshot_timestamp_column='snapshot_at'
    )
}}

select
    power_plant_id,
    power_plant_name,
    country_code,
    country_name,
    capacity_mw,
    primary_fuel,
    fuel_category,
    commissioning_year,
    plant_age_years,
    owner,
    current_timestamp as valid_from,
    current_timestamp as snapshot_at

from {{ ref('int_plants_enriched') }}

{% endsnapshot %}
