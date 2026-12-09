-- Recovered from terminal B. Replace YOUR_USER with your course database/account.
USE YOUR_USER;

-- Original terminal B line 19398
SET hive.vectorized.execution.enabled=false;

-- Original terminal B line 19400
SET hive.vectorized.execution.reduce.enabled=false;

-- Original terminal B line 19402
DROP VIEW IF EXISTS taxi13_formal_top_cells;

-- Original terminal B line 19415
DROP TABLE IF EXISTS taxi13_formal_grid_hour;

-- Original terminal B line 19428
CREATE TABLE taxi13_formal_grid_hour
STORED AS ORC
AS
SELECT
    a.endpoint,
    a.day_type,
    a.pickup_hour,
    a.grid_x,
    a.grid_y,
    CAST('-74.30' AS DOUBLE)
        + (a.grid_x + CAST('0.5' AS DOUBLE))
        * CAST('0.01' AS DOUBLE) AS longitude,
    CAST('40.45' AS DOUBLE)
        + (a.grid_y + CAST('0.5' AS DOUBLE))
        * CAST('0.01' AS DOUBLE) AS latitude,
    COUNT(*) AS trip_count,
    COUNT(*) * CAST('1.0' AS DOUBLE)
        / MAX(b.day_count) AS avg_daily_trips
FROM (
    SELECT
        'pickup' AS endpoint,
        day_type,
        pickup_hour,
        CAST(
            FLOOR(
                (CAST(pu_lon AS DOUBLE)
                    + CAST('74.30' AS DOUBLE))
                * CAST('100' AS DOUBLE)
            )
            AS INT
        ) AS grid_x,
        CAST(
            FLOOR(
                (CAST(pu_lat AS DOUBLE)
                    - CAST('40.45' AS DOUBLE))
                * CAST('100' AS DOUBLE)
            )
            AS INT
        ) AS grid_y
    FROM taxi13_formal_clean
    WHERE valid_pu = 1

    UNION ALL

    SELECT
        'dropoff' AS endpoint,
        day_type,
        pickup_hour,
        CAST(
            FLOOR(
                (CAST(do_lon AS DOUBLE)
                    + CAST('74.30' AS DOUBLE))
                * CAST('100' AS DOUBLE)
            )
            AS INT
        ) AS grid_x,
        CAST(
            FLOOR(
                (CAST(do_lat AS DOUBLE)
                    - CAST('40.45' AS DOUBLE))
                * CAST('100' AS DOUBLE)
            )
            AS INT
        ) AS grid_y
    FROM taxi13_formal_clean
    WHERE valid_do = 1
) a
JOIN taxi13_formal_day_counts b
    ON a.day_type = b.day_type
GROUP BY
    a.endpoint,
    a.day_type,
    a.pickup_hour,
    a.grid_x,
    a.grid_y;

-- Original terminal B line 20007
SELECT
    endpoint,
    COUNT(*) AS grid_hour_rows,
    MIN(grid_x) AS min_grid_x,
    MAX(grid_x) AS max_grid_x,
    MIN(grid_y) AS min_grid_y,
    MAX(grid_y) AS max_grid_y,
    SUM(
        CASE
            WHEN grid_x IS NULL
                OR grid_y IS NULL
                OR grid_x < 0
                OR grid_x > 64
                OR grid_y < 0
                OR grid_y > 49
            THEN 1
            ELSE 0
        END
    ) AS invalid_grid_rows,
    SUM(trip_count) AS total_trips
FROM taxi13_formal_grid_hour
GROUP BY endpoint
ORDER BY endpoint;

-- Original terminal B line 20302
SELECT
    g.endpoint,
    g.actual_trips,
    CASE
        WHEN g.endpoint = 'pickup'
            THEN s.valid_pickup_rows
        ELSE s.valid_dropoff_rows
    END AS expected_trips,
    CASE
        WHEN g.actual_trips =
            CASE
                WHEN g.endpoint = 'pickup'
                    THEN s.valid_pickup_rows
                ELSE s.valid_dropoff_rows
            END
        THEN 'PASS'
        ELSE 'FAIL'
    END AS check_status
FROM (
    SELECT
        endpoint,
        SUM(trip_count) AS actual_trips
    FROM taxi13_formal_grid_hour
    GROUP BY endpoint
) g
CROSS JOIN taxi13_formal_summary s
ORDER BY g.endpoint;

-- Original terminal B line 20711
CREATE OR REPLACE VIEW taxi13_formal_top_cells AS
SELECT
    endpoint,
    grid_x,
    grid_y,
    MAX(longitude) AS longitude,
    MAX(latitude) AS latitude,
    SUM(trip_count) AS trip_count
FROM taxi13_formal_grid_hour
GROUP BY
    endpoint,
    grid_x,
    grid_y;

-- Original terminal B line 20760
SELECT
    endpoint,
    COUNT(*) AS occupied_cells,
    SUM(trip_count) AS total_trips
FROM taxi13_formal_top_cells
GROUP BY endpoint
ORDER BY endpoint;

-- Original terminal B line 21545
SELECT
    g.endpoint,
    g.occupied_cells,
    g.min_grid_x,
    g.max_grid_x,
    g.min_grid_y,
    g.max_grid_y,
    g.invalid_grid_rows,
    g.actual_trips,
    CASE
        WHEN g.endpoint = 'pickup'
            THEN s.valid_pickup_rows
        ELSE s.valid_dropoff_rows
    END AS expected_trips,
    CASE
        WHEN g.actual_trips =
            CASE
                WHEN g.endpoint = 'pickup'
                    THEN s.valid_pickup_rows
                ELSE s.valid_dropoff_rows
            END
            AND g.invalid_grid_rows = 0
            AND g.occupied_cells > 1
        THEN 'PASS'
        ELSE 'FAIL'
    END AS check_status
FROM (
    SELECT
        endpoint,
        COUNT(*) AS occupied_cells,
        MIN(grid_x) AS min_grid_x,
        MAX(grid_x) AS max_grid_x,
        MIN(grid_y) AS min_grid_y,
        MAX(grid_y) AS max_grid_y,
        SUM(
            CASE
                WHEN grid_x IS NULL
                    OR grid_y IS NULL
                    OR grid_x < 0
                    OR grid_x > 64
                    OR grid_y < 0
                    OR grid_y > 49
                THEN 1
                ELSE 0
            END
        ) AS invalid_grid_rows,
        SUM(trip_count) AS actual_trips
    FROM taxi13_formal_top_cells
    GROUP BY endpoint
) g
CROSS JOIN taxi13_formal_summary s
ORDER BY g.endpoint;
