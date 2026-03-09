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
