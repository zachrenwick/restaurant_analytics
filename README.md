# restaurant_analytics

A dbt analytics project for Snowflake that models SevenRooms restaurant reservation data through a four-layer medallion architecture (**Bronze → Silver → Gold → Platinum**), culminating in Snowflake Semantic Views for Cortex Analyst and semantic SQL queries.

## What This Repo Does

1. **Generates mock SevenRooms reservation data** (`scripts/generate_sevenrooms_mock_data.py`) modeled after the SevenRooms API v2_4 `GET /2_4/reservations/export` payload (4 weeks of reservations across 4 *Harbor & Hearth* restaurant venues, ~3,500 records) and writes both raw JSONL/CSV and a dbt seed CSV.
2. **Ingests and transforms data across medallion layers in Snowflake**:
   - **Seeds (`seeds`)**: Loads `sevenrooms_reservations` with explicit Snowflake column types and source-level tests.
   - **Bronze (`bronze`)**: 1:1 raw landing table (`brz_sevenrooms__reservations`) with ingestion audit metadata (`_loaded_at`, `_source_system`).
   - **Silver (`silver`)**: Cleans, types, parses JSON arrays, and normalizes reservations (`slv_sevenrooms__reservations`) plus flattened child tables for tags (`slv_sevenrooms__reservation_tags`) and table assignments (`slv_sevenrooms__reservation_tables`).
   - **Gold (`gold`)**: Builds a dimensional star schema (7 conformed dimensions, a core reservation fact table, a many-to-many tag bridge) and a pre-aggregated daily venue performance mart (`fct_daily_venue_performance`).
   - **Platinum (`platinum`)**: Exposes Snowflake `SEMANTIC VIEW` objects (`reservation_analytics` and `daily_venue_performance`) using a custom dbt materialization (`macros/semantic_view.sql`) with facts, dimensions, metrics, synonyms, and AI verified queries for Cortex Analyst.
3. **Validates data quality** via dbt schema tests (`unique`, `not_null`, `accepted_values`, `relationships`) and singular tests enforcing cross-layer row count parity and payment math consistency.

## Data Architecture

| Layer | Schema | Materialization | Models |
| --- | --- | --- | --- |
| **Seed** | `seeds` | Seed | `sevenrooms_reservations` |
| **Bronze** | `bronze` | Table | `brz_sevenrooms__reservations` |
| **Silver** | `silver` | Table | `slv_sevenrooms__reservations`, `slv_sevenrooms__reservation_tags`, `slv_sevenrooms__reservation_tables` |
| **Gold (Dimensions)** | `gold` | Table | `dim_date`, `dim_venue`, `dim_seating_area`, `dim_client`, `dim_booking_channel`, `dim_shift`, `dim_tag` |
| **Gold (Facts & Bridges)** | `gold` | Table | `fct_reservations`, `bridge_reservation_tags`, `fct_daily_venue_performance` |
| **Platinum** | `platinum` | `semantic_view` | `reservation_analytics`, `daily_venue_performance` |

> Schema naming is controlled by `macros/generate_schema_name.sql`: non-`prod` targets prefix custom schemas with `<target_schema>_` (e.g., `PUBLIC_GOLD`), while `prod` uses the custom schema name directly (e.g., `GOLD`).

## Project Structure

```text
restaurant_analytics/
├── .github/workflows/ci.yml              # GitHub Actions: SQLFluff lint + dbt parse
├── analyses/                             # Ad-hoc analytical queries
├── data/raw/                             # Generated mock SevenRooms JSONL & CSV exports
├── macros/
│   ├── generate_schema_name.sql          # Environment-aware schema naming
│   ├── semantic_view.sql                 # Custom Snowflake SEMANTIC VIEW materialization
│   └── surrogate_key.sql                 # MD5 surrogate key generator
├── models/
│   ├── bronze/                           # Raw landing table + _bronze.yml
│   ├── silver/                           # Cleaned reservations, flattened tags & tables + _silver.yml
│   ├── gold/
│   │   ├── dimensions/                   # Conformed dimension tables
│   │   ├── facts/                        # Fact tables & tag bridge
│   │   └── _gold.yml                     # Gold model docs & data tests
│   └── platinum/                         # Snowflake Semantic Views + _platinum.yml
├── scripts/
│   └── generate_sevenrooms_mock_data.py  # Deterministic mock SevenRooms data generator
├── seeds/
│   ├── sevenrooms_reservations.csv       # Seeded reservation dataset
│   └── _seeds.yml                        # Seed column types & tests
├── snapshots/                            # SCD Type 2 snapshots
├── tests/
│   ├── assert_completed_payment_consistency.sql
│   └── assert_medallion_row_count_parity.sql
├── dbt_project.yml                       # dbt project configuration
├── dbt_projects_profiles.yml             # Profile for dbt Projects on Snowflake
├── env.yml                               # Environment config for dbt Projects on Snowflake
├── packages.yml                          # dbt package dependencies
├── pyproject.toml                        # Python (3.11+), dbt-snowflake, and SQLFluff deps
└── .sqlfluff                             # SQLFluff linting rules for Snowflake
```

## Local Setup & Usage

1. **Install dependencies** (using [uv](https://docs.astral.sh/uv/)):
   ```bash
   uv sync --group dev
   ```

2. **Configure Snowflake connection**:
   - **Local dbt**: Configure a `restaurant_analytics` profile in `~/.dbt/profiles.yml` (see `.env.example` for the expected Snowflake environment variables).
   - **dbt Projects on Snowflake**: Uses `dbt_projects_profiles.yml` and `env.yml` directly.

3. **Verify connection**:
   ```bash
   uv run dbt debug
   ```

4. **Build seeds, models, semantic views, and run all tests**:
   ```bash
   uv run dbt build
   ```

5. **(Optional) Regenerate mock SevenRooms data**:
   ```bash
   uv run python scripts/generate_sevenrooms_mock_data.py
   ```
   This deterministically (`SEED = 42`) writes `data/raw/sevenrooms_reservations.jsonl`, `data/raw/sevenrooms_reservations.csv`, and `seeds/sevenrooms_reservations.csv`.

6. **Lint SQL**:
   ```bash
   uv run sqlfluff lint models/
   ```

## Data Quality Tests

- **Schema tests**: Defined in `_seeds.yml`, `_bronze.yml`, `_silver.yml`, and `_gold.yml` covering primary key uniqueness, non-null checks, accepted status/category/segment values, and foreign-key relationships across the star schema.
- **Singular tests**:
  - `tests/assert_medallion_row_count_parity.sql`: Ensures row counts match across `sevenrooms_reservations`, `brz_sevenrooms__reservations`, `slv_sevenrooms__reservations`, and `fct_reservations`.
  - `tests/assert_completed_payment_consistency.sql`: Ensures completed reservations have non-null net payment, tip, and total payment values with consistent totals and non-negative estimated tax.

## CI

GitHub Actions (`.github/workflows/ci.yml`) runs SQLFluff linting (`uv run sqlfluff lint models/`) and `dbt parse` on pushes and pull requests to `main`.

