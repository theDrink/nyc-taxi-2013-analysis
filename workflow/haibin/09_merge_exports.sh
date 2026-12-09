#!/usr/bin/env bash
# Recovered from terminal A; replace YOUR_USER before running.
mkdir -p $HOME/nyc2013_linux_hive/results_formal
merge_csv() {
    local name="$1"
    local header="$2"
    local stage
    local output

    stage=$(mktemp -d /tmp/YOUR_USER_csv_export.XXXXXX) || return 1
    output="$HOME/nyc2013_linux_hive/results_formal/${name}.csv"

    if ! hdfs dfs -getmerge \
        "/user/YOUR_USER/tmp/taxi2013_formal_export/${name}" \
        "$stage/data.csv"; then
        printf 'STOP: merge failed for %s\n' "$name"
        return 1
    fi

    if [ ! -s "$stage/data.csv" ]; then
        printf 'STOP: empty export for %s\n' "$name"
        return 1
    fi

    if ! {
        printf '%s\n' "$header" &&
        cat "$stage/data.csv"
    } > "$stage/output.csv"; then
        printf 'STOP: CSV creation failed for %s\n' "$name"
        return 1
    fi

    mv "$stage/output.csv" "$output" || return 1

    rm "$stage/data.csv"
    rmdir "$stage"

    printf 'SAVED: %s\n' "$output"
}
merge_csv quality 'reason,row_count'
merge_csv summary 'clean_rows,valid_pickup_rows,valid_dropoff_rows'
merge_csv day_counts 'day_type,day_count'
merge_csv daily 'pickup_date,trip_count'
merge_csv monthly 'ym,trip_count,avg_daily_trips'
merge_csv hourly 'day_type,pickup_hour,trip_count,avg_daily_trips,avg_minutes'
merge_csv grid_hour 'endpoint,day_type,pickup_hour,grid_x,grid_y,longitude,latitude,trip_count,avg_daily_trips'
merge_csv top_cells 'endpoint,grid_x,grid_y,longitude,latitude,trip_count'
merge_csv validation 'check_name,actual_rows,expected_rows,check_status'
