-- Recovered from terminal B. Replace YOUR_USER with your course database/account.
USE YOUR_USER;

-- Original terminal B line 11516
CREATE EXTERNAL TABLE IF NOT EXISTS taxi13_formal_raw (
    medallion STRING,
    hack_license STRING,
    vendor_id STRING,
    rate_code STRING,
    store_and_fwd_flag STRING,
    pickup_datetime STRING,
    dropoff_datetime STRING,
    passenger_count STRING,
    trip_time_in_secs STRING,
    trip_distance STRING,
    pickup_longitude STRING,
    pickup_latitude STRING,
    dropoff_longitude STRING,
    dropoff_latitude STRING
)
ROW FORMAT SERDE
'org.apache.hadoop.hive.serde2.OpenCSVSerde'
STORED AS TEXTFILE
LOCATION '/user/YOUR_USER/tmp/taxi2013_formal/input'
TBLPROPERTIES (
    'skip.header.line.count' = '1'
);

-- Original terminal B line 11595
SELECT COUNT(*) AS sample_rows
FROM YOUR_USER.taxi13_formal_raw;

-- Original terminal B line 11790
SELECT
    CAST(
        REGEXP_EXTRACT(
            INPUT__FILE__NAME,
            'trip_data_([0-9]+)[.]csv$',
            1
        ) AS INT
    ) AS source_month,
    COUNT(*) AS sample_rows
FROM taxi13_formal_raw
GROUP BY
    CAST(
        REGEXP_EXTRACT(
            INPUT__FILE__NAME,
            'trip_data_([0-9]+)[.]csv$',
            1
        ) AS INT
    )
ORDER BY source_month;

-- Original terminal B line 13791
CREATE EXTERNAL TABLE IF NOT EXISTS taxi13_formal_calendar (
    calendar_date STRING,
    ym STRING,
    iso_weekday INT
)
ROW FORMAT DELIMITED
FIELDS TERMINATED BY ','
STORED AS TEXTFILE
LOCATION '/user/YOUR_USER/tmp/taxi2013_formal/calendar';

-- Original terminal B line 13828
SELECT
    COUNT(*) AS calendar_days,
    COUNT(DISTINCT calendar_date) AS distinct_days,
    MIN(calendar_date) AS first_date,
    MAX(calendar_date) AS last_date
FROM taxi13_formal_calendar;
