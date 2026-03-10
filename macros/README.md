# Macros

## `get_fuel_category(fuel_column)`

Classifies power plant fuels into categories: Renewable, Nuclear, Fossil, Other, Unknown.

**Parameters:**
- `fuel_column` - Column reference containing fuel type

**Returns:** String value of fuel category

**Example:**
```sql
{{ get_fuel_category('primary_fuel') }} -- in SELECT clause
```

**Categories:**
- **Renewable**: Hydro, Solar, Wind, Geothermal, Biomass, Wave and Tidal, Storage
- **Nuclear**: Nuclear
- **Fossil**: Coal, Gas, Oil, Petcoke, Cogeneration
- **Other**: Other, Waste
- **Unknown**: Anything not matched

## `calculate_co2_emissions(generation_column, fuel_column)`

Calculates CO2 emissions in tonnes based on generation (MWh) and fuel type.

**Parameters:**
- `generation_column` - Column reference with generation in MWh/GWh
- `fuel_column` - Column reference with fuel type

**Returns:** Numeric value representing CO2 emissions in tonnes

**Emission factors (tCO2/MWh):**
- Coal: 0.82 | Oil: 0.65 | Gas: 0.35 | Nuclear: 0.012
- Renewables: ~0.02 | Biomass: 0.0 (carbon neutral)

**Example:**
```sql
{{ calculate_co2_emissions('generation_gwh', 'primary_fuel') }}
```

> **Note:** Emission factors are approximate averages from IPCC guidelines.

## `calculate_capacity_utilization(generation_column, capacity_column)`

Calculates capacity utilization percentage.

**Parameters:**
- `generation_column` - Generation in GWh
- `capacity_column` - Capacity in MW

**Returns:** Capacity utilization percentage (0-100)

**Formula:** `(generation_gwh × 1000) / (capacity_mw × 8760) × 100`

**Example:**
```sql
{{ calculate_capacity_utilization('generation_gwh', 'capacity_mw') }}
```

> **Note:** Uses `safe_divide` helper to handle division by zero gracefully.
