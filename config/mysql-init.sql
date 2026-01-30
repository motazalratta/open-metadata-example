-- =============================================================================
-- MySQL Initialization for OpenMetadata
-- =============================================================================
-- Creates the Airflow database alongside the OpenMetadata database

-- Create Airflow database for the ingestion service
CREATE DATABASE IF NOT EXISTS airflow_db CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;

-- Grant permissions to OpenMetadata user
GRANT ALL PRIVILEGES ON airflow_db.* TO 'openmetadata_user'@'%';
GRANT ALL PRIVILEGES ON openmetadata_db.* TO 'openmetadata_user'@'%';

FLUSH PRIVILEGES;
