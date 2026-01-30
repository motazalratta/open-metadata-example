-- =============================================================================
-- MART LAYER: Date Dimension
-- =============================================================================
-- Standard date dimension for time-based analysis

SET search_path TO mart;

DROP TABLE IF EXISTS mart.dim_date CASCADE;

CREATE TABLE mart.dim_date (
    -- Surrogate key (YYYYMMDD format)
    date_sk INTEGER PRIMARY KEY,

    -- The date
    date_actual DATE NOT NULL,

    -- Year attributes
    year_actual INTEGER NOT NULL,
    year_name VARCHAR(10),
    is_leap_year BOOLEAN,

    -- Quarter attributes
    quarter_actual INTEGER NOT NULL,
    quarter_name VARCHAR(10),
    year_quarter VARCHAR(10),

    -- Month attributes
    month_actual INTEGER NOT NULL,
    month_name VARCHAR(20),
    month_name_abbreviated VARCHAR(5),
    year_month VARCHAR(10),

    -- Week attributes
    week_of_year INTEGER,
    week_of_month INTEGER,
    year_week VARCHAR(10),

    -- Day attributes
    day_of_month INTEGER NOT NULL,
    day_of_year INTEGER,
    day_of_week INTEGER,  -- 1=Sunday, 7=Saturday
    day_name VARCHAR(20),
    day_name_abbreviated VARCHAR(5),
    day_suffix VARCHAR(5),  -- st, nd, rd, th

    -- Business attributes
    is_weekday BOOLEAN,
    is_weekend BOOLEAN,
    is_holiday BOOLEAN DEFAULT false,
    holiday_name VARCHAR(100),

    -- Fiscal calendar (example: fiscal year starts April 1)
    fiscal_year INTEGER,
    fiscal_quarter INTEGER,
    fiscal_month INTEGER,

    -- Relative flags
    is_current_day BOOLEAN DEFAULT false,
    is_current_week BOOLEAN DEFAULT false,
    is_current_month BOOLEAN DEFAULT false,
    is_current_quarter BOOLEAN DEFAULT false,
    is_current_year BOOLEAN DEFAULT false,

    -- First/last flags
    is_first_day_of_month BOOLEAN,
    is_last_day_of_month BOOLEAN,
    is_first_day_of_quarter BOOLEAN,
    is_last_day_of_quarter BOOLEAN,
    is_first_day_of_year BOOLEAN,
    is_last_day_of_year BOOLEAN
);

COMMENT ON TABLE mart.dim_date IS 'Date dimension for time-based analysis with fiscal calendar support';

-- Generate dates from 2020 to 2026
INSERT INTO mart.dim_date
SELECT
    TO_CHAR(d, 'YYYYMMDD')::INTEGER as date_sk,
    d as date_actual,

    -- Year
    EXTRACT(YEAR FROM d)::INTEGER as year_actual,
    'Y' || EXTRACT(YEAR FROM d)::TEXT as year_name,
    (EXTRACT(YEAR FROM d)::INTEGER % 4 = 0 AND
     (EXTRACT(YEAR FROM d)::INTEGER % 100 != 0 OR EXTRACT(YEAR FROM d)::INTEGER % 400 = 0)) as is_leap_year,

    -- Quarter
    EXTRACT(QUARTER FROM d)::INTEGER as quarter_actual,
    'Q' || EXTRACT(QUARTER FROM d)::TEXT as quarter_name,
    EXTRACT(YEAR FROM d)::TEXT || '-Q' || EXTRACT(QUARTER FROM d)::TEXT as year_quarter,

    -- Month
    EXTRACT(MONTH FROM d)::INTEGER as month_actual,
    TO_CHAR(d, 'Month') as month_name,
    TO_CHAR(d, 'Mon') as month_name_abbreviated,
    TO_CHAR(d, 'YYYY-MM') as year_month,

    -- Week
    EXTRACT(WEEK FROM d)::INTEGER as week_of_year,
    CEIL(EXTRACT(DAY FROM d) / 7.0)::INTEGER as week_of_month,
    EXTRACT(YEAR FROM d)::TEXT || '-W' || LPAD(EXTRACT(WEEK FROM d)::TEXT, 2, '0') as year_week,

    -- Day
    EXTRACT(DAY FROM d)::INTEGER as day_of_month,
    EXTRACT(DOY FROM d)::INTEGER as day_of_year,
    EXTRACT(DOW FROM d)::INTEGER + 1 as day_of_week,  -- Make Sunday=1
    TO_CHAR(d, 'Day') as day_name,
    TO_CHAR(d, 'Dy') as day_name_abbreviated,
    CASE EXTRACT(DAY FROM d)::INTEGER % 10
        WHEN 1 THEN CASE WHEN EXTRACT(DAY FROM d)::INTEGER = 11 THEN 'th' ELSE 'st' END
        WHEN 2 THEN CASE WHEN EXTRACT(DAY FROM d)::INTEGER = 12 THEN 'th' ELSE 'nd' END
        WHEN 3 THEN CASE WHEN EXTRACT(DAY FROM d)::INTEGER = 13 THEN 'th' ELSE 'rd' END
        ELSE 'th'
    END as day_suffix,

    -- Business
    EXTRACT(DOW FROM d) NOT IN (0, 6) as is_weekday,
    EXTRACT(DOW FROM d) IN (0, 6) as is_weekend,
    false as is_holiday,
    NULL as holiday_name,

    -- Fiscal (FY starts April 1)
    CASE WHEN EXTRACT(MONTH FROM d) >= 4 THEN EXTRACT(YEAR FROM d)::INTEGER
         ELSE EXTRACT(YEAR FROM d)::INTEGER - 1 END as fiscal_year,
    CASE WHEN EXTRACT(MONTH FROM d) >= 4
         THEN CEIL((EXTRACT(MONTH FROM d) - 3) / 3.0)::INTEGER
         ELSE CEIL((EXTRACT(MONTH FROM d) + 9) / 3.0)::INTEGER END as fiscal_quarter,
    CASE WHEN EXTRACT(MONTH FROM d) >= 4
         THEN EXTRACT(MONTH FROM d)::INTEGER - 3
         ELSE EXTRACT(MONTH FROM d)::INTEGER + 9 END as fiscal_month,

    -- Relative (will need to be updated daily in production)
    d = CURRENT_DATE as is_current_day,
    EXTRACT(WEEK FROM d) = EXTRACT(WEEK FROM CURRENT_DATE) AND
        EXTRACT(YEAR FROM d) = EXTRACT(YEAR FROM CURRENT_DATE) as is_current_week,
    EXTRACT(MONTH FROM d) = EXTRACT(MONTH FROM CURRENT_DATE) AND
        EXTRACT(YEAR FROM d) = EXTRACT(YEAR FROM CURRENT_DATE) as is_current_month,
    EXTRACT(QUARTER FROM d) = EXTRACT(QUARTER FROM CURRENT_DATE) AND
        EXTRACT(YEAR FROM d) = EXTRACT(YEAR FROM CURRENT_DATE) as is_current_quarter,
    EXTRACT(YEAR FROM d) = EXTRACT(YEAR FROM CURRENT_DATE) as is_current_year,

    -- First/Last
    EXTRACT(DAY FROM d) = 1 as is_first_day_of_month,
    d = (DATE_TRUNC('MONTH', d) + INTERVAL '1 MONTH - 1 day')::DATE as is_last_day_of_month,
    EXTRACT(MONTH FROM d) IN (1, 4, 7, 10) AND EXTRACT(DAY FROM d) = 1 as is_first_day_of_quarter,
    d = (DATE_TRUNC('QUARTER', d) + INTERVAL '3 MONTHS - 1 day')::DATE as is_last_day_of_quarter,
    d = DATE_TRUNC('YEAR', d) as is_first_day_of_year,
    d = (DATE_TRUNC('YEAR', d) + INTERVAL '1 YEAR - 1 day')::DATE as is_last_day_of_year

FROM GENERATE_SERIES('2020-01-01'::DATE, '2026-12-31'::DATE, '1 day'::INTERVAL) as d;

-- Update US Federal Holidays (example)
UPDATE mart.dim_date SET is_holiday = true, holiday_name = 'New Year''s Day'
WHERE month_actual = 1 AND day_of_month = 1;

UPDATE mart.dim_date SET is_holiday = true, holiday_name = 'Independence Day'
WHERE month_actual = 7 AND day_of_month = 4;

UPDATE mart.dim_date SET is_holiday = true, holiday_name = 'Christmas Day'
WHERE month_actual = 12 AND day_of_month = 25;

UPDATE mart.dim_date SET is_holiday = true, holiday_name = 'Thanksgiving'
WHERE month_actual = 11 AND day_of_week = 5 AND week_of_month = 4;

-- Indexes
CREATE INDEX idx_dim_date_actual ON mart.dim_date(date_actual);
CREATE INDEX idx_dim_date_year_month ON mart.dim_date(year_actual, month_actual);
CREATE INDEX idx_dim_date_year_quarter ON mart.dim_date(year_actual, quarter_actual);
CREATE INDEX idx_dim_date_fiscal ON mart.dim_date(fiscal_year, fiscal_quarter, fiscal_month);
