# OpenMetadata Local Demo

A fully local, self-contained OpenMetadata example project demonstrating data lineage, observability, and metadata management capabilities. This project is designed to help evaluate whether OpenMetadata is suitable for complex data platform use cases.

## Table of Contents

1. [Architecture Overview](#architecture-overview)
2. [Quick Start](#quick-start)
3. [Data Model](#data-model)
4. [Lineage Demonstration](#lineage-demonstration)
5. [Data Observability](#data-observability)
6. [UI Walkthrough](#ui-walkthrough)
7. [Extensibility & Real-World Fit](#extensibility--real-world-fit)
8. [Troubleshooting](#troubleshooting)

---

## Architecture Overview

This demo runs a complete OpenMetadata stack locally using Docker Compose, with no external dependencies.

### Architecture Diagram

```
┌─────────────────────────────────────────────────────────────────────────────┐
│                           Docker Network: openmetadata-network               │
├─────────────────────────────────────────────────────────────────────────────┤
│                                                                              │
│  ┌──────────────────────────────────────────────────────────────────────┐   │
│  │                      OpenMetadata Server (:8585)                      │   │
│  │                    - REST API & GraphQL API                           │   │
│  │                    - Web UI (React)                                   │   │
│  │                    - Lineage Engine                                   │   │
│  │                    - Data Quality Engine                              │   │
│  └─────────────────────────────┬────────────────────────────────────────┘   │
│                                │                                             │
│           ┌────────────────────┼────────────────────┐                       │
│           │                    │                    │                       │
│           ▼                    ▼                    ▼                       │
│  ┌─────────────────┐  ┌─────────────────┐  ┌─────────────────┐             │
│  │  MySQL (:3306)  │  │ Elasticsearch   │  │   Ingestion     │             │
│  │                 │  │    (:9200)      │  │ Service (:8080) │             │
│  │ - OM Metadata   │  │                 │  │                 │             │
│  │ - Airflow DB    │  │ - Search Index  │  │ - Airflow       │             │
│  │                 │  │ - Full-text     │  │ - Connectors    │             │
│  └─────────────────┘  └─────────────────┘  │ - Scheduled     │             │
│                                            │   Workflows     │             │
│                                            └────────┬────────┘             │
│                                                     │                       │
│  ┌──────────────────────────────────────────────────┴───────────────────┐   │
│  │                        DATA SOURCES                                   │   │
│  │  ┌─────────────────────┐           ┌─────────────────────┐           │   │
│  │  │ PostgreSQL (:5432)  │           │   Trino (:8084)     │           │   │
│  │  │                     │◄─────────►│                     │           │   │
│  │  │ E-commerce DWH      │  federated│ Query Federation    │           │   │
│  │  │ - raw schema        │  queries  │ - Cross-source      │           │   │
│  │  │ - staging schema    │           │   queries           │           │   │
│  │  │ - mart schema       │           │ - Complex lineage   │           │   │
│  │  │ - quality schema    │           │                     │           │   │
│  │  └─────────────────────┘           └─────────────────────┘           │   │
│  └──────────────────────────────────────────────────────────────────────┘   │
│                                                                              │
└─────────────────────────────────────────────────────────────────────────────┘
```

### Component Descriptions

| Component | Purpose | Port |
|-----------|---------|------|
| **OpenMetadata Server** | Core metadata server with REST API and web UI | 8585 |
| **MySQL** | Stores OpenMetadata metadata and Airflow state | 3306 |
| **Elasticsearch** | Powers search functionality across all metadata | 9200 |
| **Ingestion Service** | Airflow-based ingestion orchestration | 8080 |
| **PostgreSQL Warehouse** | Sample data warehouse with complex schema | 5432 |
| **Trino** | Query federation engine for cross-source lineage | 8084 |

### Why These Components?

- **PostgreSQL** was chosen as the primary warehouse because:
  - Excellent view support for demonstrating view-based lineage
  - Native support for multiple schemas (raw/staging/mart layers)
  - Materialized views for performance patterns
  - Strong OpenMetadata connector support

- **Trino** was included to demonstrate:
  - Query federation across data sources
  - Complex cross-source lineage scenarios
  - Enterprise-grade query patterns

---

## Quick Start

### Prerequisites

- Docker Desktop 4.0+ (or Docker Engine 20.10+)
- Docker Compose v2+
- 8GB+ RAM allocated to Docker
- 10GB+ free disk space

### One-Command Setup

```bash
# Clone and start everything
git clone <repository-url>
cd open-metadata-example

# Run the setup script (starts services + runs initial ingestion)
./scripts/setup.sh
```

### Manual Setup

```bash
# 1. Start all services
docker compose up -d

# 2. Wait for services to be healthy (2-3 minutes)
docker compose ps

# 3. Run metadata ingestion
./scripts/run-ingestion.sh all
```

### Access Points

| Service | URL | Credentials |
|---------|-----|-------------|
| OpenMetadata UI | http://localhost:8585 | No auth (demo mode) |
| Airflow UI | http://localhost:8080 | admin / admin |
| PostgreSQL | localhost:5432 | warehouse_user / warehouse_password |
| Elasticsearch | http://localhost:9200 | No auth |
| Trino | http://localhost:8084 | No auth |

---

## Data Model

The demo includes a realistic e-commerce data warehouse with multiple layers demonstrating data engineering best practices.

### Schema Architecture

```
┌─────────────────────────────────────────────────────────────────────────┐
│                        E-COMMERCE DATA WAREHOUSE                         │
├─────────────────────────────────────────────────────────────────────────┤
│                                                                          │
│  RAW LAYER (raw schema)                                                  │
│  └── Source extracts with data quality issues                           │
│      ├── customers      - CRM extract (16 records)                      │
│      ├── products       - Catalog extract (20 records)                  │
│      ├── orders         - Transaction extract (15 records)              │
│      └── order_items    - Line items (25 records)                       │
│                                    │                                     │
│                                    ▼ ETL                                 │
│  STAGING LAYER (staging schema)                                          │
│  └── Cleaned and standardized data                                      │
│      ├── stg_customers  - Deduplicated, validated customers             │
│      ├── stg_products   - Standardized catalog                          │
│      ├── stg_orders     - Cleaned orders                                │
│      └── stg_order_items - Validated line items                         │
│                                    │                                     │
│                                    ▼ Transform                           │
│  MART LAYER (mart schema)                                                │
│  └── Business-ready dimensional model                                   │
│      ├── dim_customer   - SCD Type 2 customer dimension                 │
│      ├── dim_product    - Product dimension with hierarchy              │
│      ├── dim_category   - Category hierarchy dimension                  │
│      ├── dim_date       - Date dimension (2020-2026)                    │
│      ├── fact_order     - Order transaction fact                        │
│      ├── fact_order_item - Order line item fact                         │
│      ├── agg_daily_sales - Daily aggregated metrics                     │
│      └── agg_product_performance - Product performance metrics          │
│                                                                          │
│  QUALITY LAYER (quality schema)                                          │
│  └── Data quality monitoring                                            │
│      ├── table_freshness - Freshness tracking                           │
│      ├── table_volume    - Volume monitoring                            │
│      ├── column_quality  - Column-level metrics                         │
│      └── schema_changes  - Schema drift detection                       │
│                                                                          │
└─────────────────────────────────────────────────────────────────────────┘
```

### Key Data Features

1. **Slowly Changing Dimension (SCD Type 2)**
   - `dim_customer` tracks historical changes with `effective_from`, `effective_to`, `is_current`
   - Demonstrates how to model customer attribute changes over time

2. **Data Quality Issues (Intentional)**
   - Missing values (NULL first names, empty phones)
   - Format inconsistencies (dates in different formats)
   - Invalid data (malformed emails, negative stock)
   - These demonstrate OpenMetadata's data quality detection

3. **Complex Relationships**
   - Multi-level fact tables (order → order_item)
   - Dimension hierarchies (category → subcategory → product)
   - Cross-schema references (raw → staging → mart)

---

## Lineage Demonstration

### Automatic Lineage Extraction

OpenMetadata automatically extracts lineage from:

1. **View Definitions**
   ```sql
   -- staging.stg_customers references raw.customers
   CREATE VIEW staging.stg_customers AS
   SELECT ... FROM raw.customers;
   ```

2. **Materialized Views**
   ```sql
   -- Materialized staging views reference regular views
   CREATE MATERIALIZED VIEW staging.stg_customers_mv AS
   SELECT * FROM staging.stg_customers;
   ```

3. **Fact Table Loads**
   ```sql
   -- mart.fact_order joins staging tables
   INSERT INTO mart.fact_order
   SELECT ... FROM staging.stg_orders o
   JOIN mart.dim_customer c ON o.customer_id = c.customer_id;
   ```

### Lineage Paths in This Demo

```
Table-Level Lineage:

raw.customers ──► staging.stg_customers ──► staging.stg_customers_mv ──► mart.dim_customer
                                                                      └──► mart.fact_order

raw.products ──► staging.stg_products ──► staging.stg_products_mv ──► mart.dim_product
                                                                   └──► mart.fact_order_item

raw.orders ──► staging.stg_orders ──► staging.stg_orders_mv ──► mart.fact_order
                                                             └──► mart.agg_daily_sales

raw.order_items ──► staging.stg_order_items ──► staging.stg_order_items_mv ──► mart.fact_order_item
```

### Column-Level Lineage

OpenMetadata tracks column-level lineage where SQL parsing is successful:

```
raw.customers.email
    └──► staging.stg_customers.email (transformed: lowercased, validated)
         └──► mart.dim_customer.email
```

### Running Lineage Ingestion

```bash
# Extract lineage from view definitions
./scripts/run-ingestion.sh lineage
```

---

## Data Observability

### Freshness Monitoring

The demo includes freshness tracking in `quality.table_freshness`:

```sql
-- Check current freshness status
SELECT schema_name, table_name, freshness_status, hours_since_update
FROM quality.table_freshness;
```

Freshness statuses:
- `fresh`: Within expected update window
- `warning`: Approaching stale threshold
- `stale`: Exceeded stale threshold
- `critical`: Significantly overdue

### Volume Monitoring

Track row count changes in `quality.table_volume`:

```sql
-- Check for volume anomalies
SELECT table_name, row_count, row_count_change_pct, volume_status
FROM quality.table_volume
WHERE is_anomaly = true;
```

### Column Quality Profiling

After running the profiler, view column-level metrics:

```sql
-- View column quality metrics
SELECT table_name, column_name, null_percentage, quality_score, quality_status
FROM quality.column_quality
ORDER BY quality_score;
```

### Schema Change Detection

Track schema drift in `quality.schema_changes`:

```sql
-- View detected schema changes
SELECT table_name, change_type, column_name, impact_level
FROM quality.schema_changes
WHERE resolved_at IS NULL;
```

### Simulating Data Issues

To demonstrate observability features:

```bash
# Run the simulation script
./scripts/simulate-data-issues.sh
```

This simulates:
- Late data arrival (72+ hours stale)
- Volume spike (3000% increase)
- Null spike (15% nulls in email)
- Schema changes (columns added/removed)

---

## UI Walkthrough

### 1. Dataset Catalog

**Navigate to:** http://localhost:8585 → Explore → Tables

You'll see:
- All tables organized by database → schema → table
- Quick filters by tags, owners, tiers
- Search across all metadata

**Key tables to explore:**
- `postgres_warehouse.ecommerce_dwh.mart.dim_customer` - SCD Type 2 dimension
- `postgres_warehouse.ecommerce_dwh.mart.fact_order` - Transaction fact
- `postgres_warehouse.ecommerce_dwh.raw.customers` - Raw data with quality issues

### 2. Lineage Graph

**Navigate to:** Any table → Lineage tab

For `mart.fact_order`:
1. Click the table in Explore
2. Go to "Lineage" tab
3. You'll see upstream tables (stg_orders, dim_customer, dim_date)
4. Click "Column Lineage" toggle for column-level view

### 3. Data Profiler Results

**Navigate to:** Any table → Profiler tab

After running the profiler, you'll see:
- Row count trends
- Column statistics (nulls, distinct values, min/max)
- Sample data preview
- Data distribution histograms

### 4. Data Quality

**Navigate to:** Quality → Test Suites

Create and run data quality tests:
- Column null checks
- Uniqueness tests
- Referential integrity
- Custom SQL tests

### 5. Glossary & Tags

**Navigate to:** Govern → Glossary

Create business terms:
- "Customer Lifetime Value"
- "Gross Revenue"
- "Active Customer"

Tag tables and columns with these terms for business context.

### 6. Owners & Teams

**Navigate to:** Settings → Teams

Create teams and assign ownership:
- Data Engineering team owns raw/staging
- Analytics team owns mart
- Assign specific table owners

---

## Extensibility & Real-World Fit

### Scaling This Setup

**Adding More Warehouses:**

1. Add service to `docker-compose.yml`:
   ```yaml
   clickhouse:
     image: clickhouse/clickhouse-server:latest
     ports:
       - "8123:8123"
   ```

2. Create ingestion config in `ingestion/`:
   ```yaml
   source:
     type: Clickhouse
     serviceName: clickhouse_analytics
     # ... connection details
   ```

3. Run ingestion:
   ```bash
   docker exec openmetadata-ingestion \
     metadata ingest -c /opt/airflow/dags/ingestion/clickhouse.yaml
   ```

**Adding Streaming (Kafka):**

```yaml
# docker-compose.yml addition
kafka:
  image: confluentinc/cp-kafka:7.5.0
  # ... configuration
```

```yaml
# ingestion/kafka_metadata.yaml
source:
  type: Kafka
  serviceName: kafka_events
  sourceConfig:
    config:
      type: MessagingMetadata
```

### When OpenMetadata is a Good Fit

✅ **Use OpenMetadata when:**
- You need a central metadata catalog across multiple data sources
- Data lineage tracking is important for compliance or debugging
- You want automated metadata discovery (no manual registration)
- Team collaboration on data assets is needed (ownership, glossary)
- You need data quality monitoring integrated with your catalog
- You're building a modern data stack with many tools

### When OpenMetadata May Not Be Ideal

⚠️ **Consider alternatives when:**
- You need **real-time** lineage from streaming pipelines (OM is batch-oriented)
- You require **code-level lineage** (e.g., Python transformations) - OM focuses on SQL
- You need **extremely complex column lineage** in nested transformations
- You're in a **highly regulated environment** requiring certified lineage (commercial tools may be better)
- You have **limited engineering resources** - OM requires maintenance

### Limitations Observed

1. **Column Lineage Parsing**
   - Works well for simple SELECT statements
   - Complex CTEs, window functions may not parse fully
   - Dynamic SQL or programmatic transformations not tracked

2. **Query Log Lineage**
   - Requires query log access (pg_stat_statements, etc.)
   - High-volume systems may have performance overhead
   - Not all queries are captured

3. **dbt Integration**
   - Requires dbt artifact files (manifest.json, catalog.json)
   - Must regenerate artifacts after model changes
   - Column lineage depends on dbt's parsing

4. **Performance at Scale**
   - Elasticsearch requires tuning for large catalogs
   - Profiler can be slow on large tables
   - Ingestion parallelism has limits

---

## Project Structure

```
open-metadata-example/
├── docker-compose.yml          # All service definitions
├── .env                        # Environment variables
├── README.md                   # This file
│
├── config/
│   ├── mysql-init.sql          # MySQL initialization
│   ├── postgres-init.sh        # PostgreSQL schema setup
│   └── trino/                  # Trino configuration
│       ├── config.properties
│       ├── node.properties
│       ├── jvm.config
│       └── catalog/
│           └── postgresql.properties
│
├── sql/
│   ├── raw/                    # Raw layer DDL + data
│   │   ├── 01-customers.sql
│   │   ├── 02-products.sql
│   │   └── 03-orders.sql
│   ├── staging/                # Staging layer (views)
│   │   ├── 01-stg_customers.sql
│   │   ├── 02-stg_products.sql
│   │   └── 03-stg_orders.sql
│   └── mart/                   # Mart layer (facts, dims, aggs)
│       ├── 01-dim_customers.sql
│       ├── 02-dim_products.sql
│       ├── 03-dim_date.sql
│       ├── 04-fact_orders.sql
│       ├── 05-aggregates.sql
│       └── 06-quality_metrics.sql
│
├── ingestion/                  # OpenMetadata ingestion configs
│   ├── postgres_metadata.yaml
│   ├── postgres_profiler.yaml
│   ├── postgres_lineage.yaml
│   ├── postgres_quality.yaml
│   ├── trino_metadata.yaml
│   └── dbt_lineage.yaml
│
├── dbt/
│   └── ecommerce_transforms/   # dbt project for lineage demo
│       ├── dbt_project.yml
│       ├── profiles.yml
│       └── models/
│           ├── staging/
│           └── mart/
│
└── scripts/
    ├── setup.sh                # One-command setup
    ├── run-ingestion.sh        # Ingestion runner
    └── simulate-data-issues.sh # DQ issue simulation
```

---

## Troubleshooting

### Services Won't Start

```bash
# Check service status
docker compose ps

# View logs for a specific service
docker compose logs openmetadata-server
docker compose logs mysql
docker compose logs elasticsearch
```

### OpenMetadata Server Not Ready

The server takes 2-3 minutes to initialize. Check:

```bash
# View server logs
docker logs openmetadata-server -f

# Check health endpoint
curl http://localhost:8585/api/v1/system/version
```

### Ingestion Failures

```bash
# View ingestion logs
docker logs openmetadata-ingestion -f

# Re-run specific ingestion
./scripts/run-ingestion.sh metadata
```

### Reset Everything

```bash
# Stop and remove all containers + volumes
docker compose down -v

# Start fresh
./scripts/setup.sh
```

### Memory Issues

If services crash with OOM:

```bash
# Increase Docker memory to 8GB+
# Docker Desktop → Settings → Resources → Memory

# Or reduce Elasticsearch memory in docker-compose.yml:
# ES_JAVA_OPTS=-Xms256m -Xmx256m
```

---

## Commands Reference

```bash
# Start services
docker compose up -d

# Stop services
docker compose down

# Stop and remove volumes (full reset)
docker compose down -v

# View logs
docker compose logs -f [service-name]

# Run all ingestion
./scripts/run-ingestion.sh all

# Run specific ingestion
./scripts/run-ingestion.sh metadata
./scripts/run-ingestion.sh profiler
./scripts/run-ingestion.sh lineage

# Simulate data quality issues
./scripts/simulate-data-issues.sh

# Connect to PostgreSQL
docker exec -it postgres-warehouse psql -U warehouse_user -d ecommerce_dwh

# Connect to MySQL (OpenMetadata DB)
docker exec -it openmetadata-mysql mysql -u openmetadata_user -popenmetadata_password openmetadata_db
```

---

## License

This demo project is provided for evaluation and educational purposes.

OpenMetadata is licensed under the Apache License 2.0.
