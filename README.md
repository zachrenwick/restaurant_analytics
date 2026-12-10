# restaurant_analytics

dbt v2 analytics project for Snowflake.

## Project Structure

```text
restaurant_analytics/
├── .github/workflows/ci.yml   # GitHub Actions: SQLFluff lint + dbt parse
├── analyses/                  # Ad-hoc analytical queries
├── macros/                    # Custom Jinja macros (e.g., generate_schema_name)
├── models/
│   ├── staging/               # 1:1 cleaned source models (views)
│   ├── intermediate/          # Reusable intermediate transformations (ephemeral)
│   └── marts/                 # Business-facing facts & dimensions (tables)
├── seeds/                     # Static CSV reference data
├── snapshots/                 # SCD Type 2 snapshots
├── tests/                     # Singular data tests
├── dbt_project.yml            # dbt v2 project configuration
├── packages.yml               # dbt package dependencies
├── profiles.example.yml       # Snowflake profile template (copy to profiles.yml)
├── pyproject.toml             # Python / dbt / SQLFluff dependencies
└── .sqlfluff                  # SQLFluff linting rules for Snowflake
```

## Local Setup

1. **Install dependencies** (using [uv](https://docs.astral.sh/uv/)):
   ```bash
   uv sync --group dev
   ```

2. **Configure Snowflake credentials**:
   - Copy `profiles.example.yml` to `~/.dbt/profiles.yml` (or `./profiles.yml`, which is gitignored).
   - Copy `.env.example` to `.env` and fill in your Snowflake account/user/role/database/warehouse/schema.

3. **Install dbt packages & verify connection**:
   ```bash
   uv run dbt deps
   uv run dbt debug
   ```

4. **Run models & tests**:
   ```bash
   uv run dbt build
   ```

5. **Lint SQL**:
   ```bash
   uv run sqlfluff lint models/
   ```

## Publishing to GitHub

When you're ready to publish:

```bash
git init -b main
git add .
git commit -m "Initial dbt v2 Snowflake project scaffold"
gh repo create restaurant_analytics --private --source=. --push
```
