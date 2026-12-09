-- Recovered from terminal B. Replace YOUR_USER with your course database/account.
USE YOUR_USER;

-- Original terminal B line 14057
CREATE OR REPLACE VIEW taxi13_formal_day_counts AS
SELECT
    CASE
        WHEN iso_weekday IN (6, 7)
            THEN 'weekend'
        ELSE 'weekday'
    END AS day_type,

    COUNT(*) AS day_count

FROM taxi13_formal_calendar

GROUP BY
    CASE
        WHEN iso_weekday IN (6, 7)
            THEN 'weekend'
        ELSE 'weekday'
    END;

-- Original terminal B line 14349
CREATE OR REPLACE VIEW taxi13_formal_daily AS
SELECT
    a.calendar_date AS pickup_date,
    COUNT(b.pickup_date) AS trip_count

FROM taxi13_formal_calendar a

LEFT JOIN taxi13_formal_clean b
ON a.calendar_date = b.pickup_date

GROUP BY a.calendar_date;

-- Original terminal B line 14988
CREATE OR REPLACE VIEW taxi13_formal_monthly AS
SELECT
    SUBSTR(pickup_date, 1, 7) AS ym,

    SUM(trip_count) AS trip_count,

    SUM(trip_count) * 1.0 / COUNT(*) AS avg_daily_trips

FROM taxi13_formal_daily

GROUP BY SUBSTR(pickup_date, 1, 7);

-- Original terminal B line 15799
CREATE OR REPLACE VIEW taxi13_formal_hourly AS
SELECT
    a.day_type,
    a.pickup_hour,

    COUNT(*) AS trip_count,

    COUNT(*) * 1.0 / MAX(b.day_count) AS avg_daily_trips,

    AVG(a.duration_s) / 60.0 AS avg_minutes

FROM taxi13_formal_clean a

JOIN taxi13_formal_day_counts b
ON a.day_type = b.day_type

GROUP BY
    a.day_type,
    a.pickup_hour;

-- Original terminal B line 14115
SELECT *
FROM taxi13_formal_day_counts
ORDER BY day_type;

-- Original terminal B line 14703
SELECT COUNT(*) AS daily_rows
FROM taxi13_formal_daily;

-- Original terminal B line 15023
SELECT *
FROM taxi13_formal_monthly
ORDER BY ym;

-- Original terminal B line 15854
SELECT *
FROM taxi13_formal_hourly
ORDER BY day_type, pickup_hour;
