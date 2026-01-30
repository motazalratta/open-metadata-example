#!/bin/bash
# =============================================================================
# PostgreSQL Data Warehouse Initialization Script
# =============================================================================
# This script creates the schema structure and executes SQL files in order

set -e

echo "Creating warehouse schemas..."

psql -v ON_ERROR_STOP=1 --username "$POSTGRES_USER" --dbname "$POSTGRES_DB" <<-EOSQL
    -- Create schemas for data warehouse layers
    CREATE SCHEMA IF NOT EXISTS raw;
    CREATE SCHEMA IF NOT EXISTS staging;
    CREATE SCHEMA IF NOT EXISTS mart;
    CREATE SCHEMA IF NOT EXISTS quality;

    -- Grant permissions
    GRANT ALL ON SCHEMA raw TO $POSTGRES_USER;
    GRANT ALL ON SCHEMA staging TO $POSTGRES_USER;
    GRANT ALL ON SCHEMA mart TO $POSTGRES_USER;
    GRANT ALL ON SCHEMA quality TO $POSTGRES_USER;

    -- Add schema comments for documentation
    COMMENT ON SCHEMA raw IS 'Raw data landing zone - source system extracts';
    COMMENT ON SCHEMA staging IS 'Staging layer - cleaned and transformed data';
    COMMENT ON SCHEMA mart IS 'Data mart layer - business-ready aggregates and dimensions';
    COMMENT ON SCHEMA quality IS 'Data quality metrics and monitoring tables';

    -- Create extension for advanced functions
    CREATE EXTENSION IF NOT EXISTS "uuid-ossp";
EOSQL

echo "Schemas created successfully."
