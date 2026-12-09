-- Recovered from terminal B. Replace YOUR_USER with your course database/account.
USE YOUR_USER;

-- Original terminal B line 22045
SET hive.vectorized.execution.enabled=false;

-- Original terminal B line 22047
SET hive.vectorized.execution.reduce.enabled=false;

-- Original terminal B line 22049
SET hive.exec.compress.output=false;

-- Original terminal B line 22051
CREATE OR REPLACE VIEW taxi13_formal_validation AS
SELECT
    'daily_total' AS check_name,
    a.actual_rows,
    s.clean_rows AS expected_rows
FROM (
    SELECT SUM(trip_count) AS actual_rows
    FROM taxi13_formal_daily
) a
CROSS JOIN taxi13_formal_summary s

UNION ALL

SELECT
    'monthly_total' AS check_name,
    a.actual_rows,
    s.clean_rows AS expected_rows
FROM (
    SELECT SUM(trip_count) AS actual_rows
    FROM taxi13_formal_monthly
) a
CROSS JOIN taxi13_formal_summary s

UNION ALL

SELECT
    'hourly_total' AS check_name,
    a.actual_rows,
    s.clean_rows AS expected_rows
FROM (
    SELECT SUM(trip_count) AS actual_rows
    FROM taxi13_formal_hourly
) a
CROSS JOIN taxi13_formal_summary s

UNION ALL

SELECT
    'pickup_grid_total' AS check_name,
    a.actual_rows,
    s.valid_pickup_rows AS expected_rows
FROM (
    SELECT SUM(trip_count) AS actual_rows
    FROM taxi13_formal_grid_hour
    WHERE endpoint = 'pickup'
) a
CROSS JOIN taxi13_formal_summary s

UNION ALL

SELECT
    'dropoff_grid_total' AS check_name,
    a.actual_rows,
    s.valid_dropoff_rows AS expected_rows
FROM (
    SELECT SUM(trip_count) AS actual_rows
    FROM taxi13_formal_grid_hour
    WHERE endpoint = 'dropoff'
) a
CROSS JOIN taxi13_formal_summary s;

-- Original terminal B line 22231
SELECT
    check_name,
    actual_rows,
    expected_rows,
    CASE
        WHEN actual_rows = expected_rows THEN 'PASS'
        ELSE 'FAIL'
    END AS check_status
FROM taxi13_formal_validation
ORDER BY check_name;

-- Original terminal B line 23531
INSERT OVERWRITE DIRECTORY
'/user/YOUR_USER/tmp/taxi2013_formal_export/quality'
ROW FORMAT DELIMITED
FIELDS TERMINATED BY ','
STORED AS TEXTFILE
SELECT
    reason,
    row_count
FROM taxi13_formal_quality
ORDER BY reason;

-- Original terminal B line 23783
INSERT OVERWRITE DIRECTORY
'/user/YOUR_USER/tmp/taxi2013_formal_export/summary'
ROW FORMAT DELIMITED
FIELDS TERMINATED BY ','
STORED AS TEXTFILE
SELECT
    clean_rows,
    valid_pickup_rows,
    valid_dropoff_rows
FROM taxi13_formal_summary;

-- Original terminal B line 23960
INSERT OVERWRITE DIRECTORY
'/user/YOUR_USER/tmp/taxi2013_formal_export/daily'
ROW FORMAT DELIMITED
FIELDS TERMINATED BY ','
STORED AS TEXTFILE
SELECT
    pickup_date,
    trip_count
FROM taxi13_formal_daily
ORDER BY pickup_date;

-- Original terminal B line 24282
INSERT OVERWRITE DIRECTORY
'/user/YOUR_USER/tmp/taxi2013_formal_export/monthly'
ROW FORMAT DELIMITED
FIELDS TERMINATED BY ','
STORED AS TEXTFILE
SELECT
    ym,
    trip_count,
    ROUND(avg_daily_trips, 4) AS avg_daily_trips
FROM taxi13_formal_monthly
ORDER BY ym;

-- Original terminal B line 24655
INSERT OVERWRITE DIRECTORY
'/user/YOUR_USER/tmp/taxi2013_formal_export/hourly'
ROW FORMAT DELIMITED
FIELDS TERMINATED BY ','
STORED AS TEXTFILE
SELECT
    day_type,
    pickup_hour,
    trip_count,
    ROUND(avg_daily_trips, 4) AS avg_daily_trips,
    ROUND(avg_minutes, 4) AS avg_minutes
FROM taxi13_formal_hourly
ORDER BY day_type, pickup_hour;

-- Original terminal B line 25007
INSERT OVERWRITE DIRECTORY
'/user/YOUR_USER/tmp/taxi2013_formal_export/grid_hour'
ROW FORMAT DELIMITED
FIELDS TERMINATED BY ','
STORED AS TEXTFILE
SELECT
    endpoint,
    day_type,
    pickup_hour,
    grid_x,
    grid_y,
    ROUND(longitude, 6) AS longitude,
    ROUND(latitude, 6) AS latitude,
    trip_count,
    ROUND(avg_daily_trips, 4) AS avg_daily_trips
FROM taxi13_formal_grid_hour
ORDER BY
    endpoint,
    day_type,
    pickup_hour,
    grid_x,
    grid_y;

-- Original terminal B line 25250
INSERT OVERWRITE DIRECTORY
'/user/YOUR_USER/tmp/taxi2013_formal_export/top_cells'
ROW FORMAT DELIMITED
FIELDS TERMINATED BY ','
STORED AS TEXTFILE
SELECT
    endpoint,
    grid_x,
    grid_y,
    ROUND(longitude, 6) AS longitude,
    ROUND(latitude, 6) AS latitude,
    trip_count
FROM taxi13_formal_top_cells
ORDER BY endpoint, trip_count DESC, grid_x, grid_y;

-- Original terminal B line 25515
INSERT OVERWRITE DIRECTORY
'/user/YOUR_USER/tmp/taxi2013_formal_export/validation'
ROW FORMAT DELIMITED
FIELDS TERMINATED BY ','
STORED AS TEXTFILE
SELECT
    check_name,
    actual_rows,
    expected_rows,
    CASE
        WHEN actual_rows = expected_rows THEN 'PASS'
        ELSE 'FAIL'
    END AS check_status
FROM taxi13_formal_validation
ORDER BY check_name;

-- Original terminal B line 27088
INSERT OVERWRITE DIRECTORY
'/user/YOUR_USER/tmp/taxi2013_formal_export/day_counts'
ROW FORMAT DELIMITED
FIELDS TERMINATED BY ','
STORED AS TEXTFILE
SELECT
    day_type,
    day_count
FROM taxi13_formal_day_counts
ORDER BY day_type;
