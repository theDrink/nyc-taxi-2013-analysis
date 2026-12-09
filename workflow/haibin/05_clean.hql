-- Recovered from terminal B. Replace YOUR_USER with your course database/account.
USE YOUR_USER;

-- Original terminal B line 12097
CREATE OR REPLACE VIEW taxi13_formal_typed AS
SELECT
    CAST(TRIM(pickup_datetime) AS TIMESTAMP) AS pickup_ts,

    CAST(TRIM(dropoff_datetime) AS TIMESTAMP) AS dropoff_ts,

    CAST(TRIM(passenger_count) AS INT) AS passengers,

    CAST(TRIM(trip_distance) AS DOUBLE) AS miles,

    CAST(TRIM(pickup_longitude) AS DOUBLE) AS pu_lon,

    CAST(TRIM(pickup_latitude) AS DOUBLE) AS pu_lat,

    CAST(TRIM(dropoff_longitude) AS DOUBLE) AS do_lon,

    CAST(TRIM(dropoff_latitude) AS DOUBLE) AS do_lat,

    UNIX_TIMESTAMP(
        TRIM(dropoff_datetime),
        'yyyy-MM-dd HH:mm:ss'
    ) -
    UNIX_TIMESTAMP(
        TRIM(pickup_datetime),
        'yyyy-MM-dd HH:mm:ss'
    ) AS duration_s

FROM taxi13_formal_raw;

-- Original terminal B line 12173
DROP TABLE IF EXISTS taxi13_formal_classified;

-- Original terminal B line 12186
CREATE TABLE taxi13_formal_classified
STORED AS ORC
AS
SELECT
    *,
    CASE
        WHEN pickup_ts IS NULL OR dropoff_ts IS NULL
            THEN 'missing_time'

        WHEN YEAR(pickup_ts) <> 2013
            THEN 'outside_2013'

        WHEN duration_s IS NULL
            OR duration_s < 60
            OR duration_s > 14400
            THEN 'invalid_duration'

        WHEN miles IS NULL
            OR NOT (miles > 0 AND miles <= 100)
            THEN 'invalid_distance'

        WHEN passengers IS NULL
            OR passengers NOT BETWEEN 1 AND 6
            THEN 'invalid_passengers'

        WHEN NOT (miles * 3600.0 / duration_s <= 100)
            THEN 'invalid_speed'

        ELSE 'keep'
    END AS reason

FROM taxi13_formal_typed;

-- Original terminal B line 12361
DROP TABLE IF EXISTS taxi13_formal_clean;

-- Original terminal B line 12374
CREATE TABLE taxi13_formal_clean
STORED AS ORC
AS
SELECT
    *,

    CAST(TO_DATE(pickup_ts) AS STRING) AS pickup_date,

    SUBSTR(CAST(pickup_ts AS STRING), 1, 7) AS ym,

    HOUR(pickup_ts) AS pickup_hour,

    CASE
        WHEN DAYOFWEEK(pickup_ts) IN (1, 7)
            THEN 'weekend'
        ELSE 'weekday'
    END AS day_type,

    CASE
        WHEN pu_lon >= -74.30
            AND pu_lon < -73.65
            AND pu_lat >= 40.45
            AND pu_lat < 40.95
            THEN 1
        ELSE 0
    END AS valid_pu,

    CASE
        WHEN do_lon >= -74.30
            AND do_lon < -73.65
            AND do_lat >= 40.45
            AND do_lat < 40.95
            THEN 1
        ELSE 0
    END AS valid_do

FROM taxi13_formal_classified

WHERE reason = 'keep';

-- Original terminal B line 12570
CREATE OR REPLACE VIEW taxi13_formal_quality AS
SELECT
    reason,
    COUNT(*) AS row_count
FROM taxi13_formal_classified
GROUP BY reason;

-- Original terminal B line 12598
CREATE OR REPLACE VIEW taxi13_formal_summary AS
SELECT
    COUNT(*) AS clean_rows,
    COALESCE(SUM(valid_pu), 0) AS valid_pickup_rows,
    COALESCE(SUM(valid_do), 0) AS valid_dropoff_rows
FROM taxi13_formal_clean;

-- Original terminal B line 12626
SELECT *
FROM taxi13_formal_quality
ORDER BY row_count DESC;

-- Original terminal B line 12864
SELECT
    SUM(row_count) AS classified_rows,

    SUM(
        CASE
            WHEN reason = 'keep' THEN row_count
            ELSE 0
        END
    ) AS keep_rows

FROM taxi13_formal_quality;

-- Original terminal B line 13105
SELECT *
FROM taxi13_formal_summary;

-- Original terminal B line 13261
SELECT
    MIN(pickup_ts) AS first_pickup,
    MAX(pickup_ts) AS last_pickup,
    COUNT(DISTINCT ym) AS months_present,
    COUNT(DISTINCT pickup_date) AS days_present
FROM taxi13_formal_clean;

-- Original terminal B line 13458
SELECT
    ym,
    COUNT(*) AS clean_rows
FROM taxi13_formal_clean
GROUP BY ym
ORDER BY ym;
