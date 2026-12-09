#!/usr/bin/env bash
# Recovered from terminal A; replace YOUR_USER before running.
(
    set -e
    set -o pipefail

    TAXI_WORK=/tmp/YOUR_USER_taxi2013
    TAXI_INPUT=/user/YOUR_USER/tmp/taxi2013_formal/input
    TAXI_CALENDAR=/user/YOUR_USER/tmp/taxi2013_formal/calendar
    TAXI_RECORDS="$HOME/nyc2013_linux_hive/records"

    if [ ! -s "$TAXI_WORK/formal_sample.ready" ]; then
        printf 'STOP: READY_FOR_HDFS record is missing.\n'
        exit 1
    fi

    MANIFEST_MONTHS=$(awk -F, \
        'NR>1 {n++} END {print n+0}' \
        "$TAXI_WORK/formal_manifest.csv")

    FILE_COUNT=$(find "$TAXI_WORK/formal_sample" \
        -maxdepth 1 -type f -name 'trip_data_*.csv' |
        wc -l)

    if [ "$MANIFEST_MONTHS" -ne 12 ] || [ "$FILE_COUNT" -ne 12 ]; then
        printf 'STOP: expected 12 manifest records and 12 sample CSV files.\n'
        exit 1
    fi

    TOTAL_ROWS=0
    TOTAL_BYTES=0

    printf 'source_month,sample_rows,sample_bytes\n'

    for MONTH in {1..12}; do
        SAMPLE_FILE="$TAXI_WORK/formal_sample/trip_data_${MONTH}.csv"

        MATCH_COUNT=$(awk -F, -v m="$MONTH" \
            'NR>1 && $1==m {n++} END {print n+0}' \
            "$TAXI_WORK/formal_manifest.csv")

        if [ "$MATCH_COUNT" -ne 1 ] || [ ! -s "$SAMPLE_FILE" ]; then
            printf 'STOP: missing or duplicate month %s.\n' "$MONTH"
            exit 1
        fi

        EXPECTED_ROWS=$(awk -F, -v m="$MONTH" \
            'NR>1 && $1==m {print $4}' \
            "$TAXI_WORK/formal_manifest.csv")

        EXPECTED_BYTES=$(awk -F, -v m="$MONTH" \
            'NR>1 && $1==m {print $5}' \
            "$TAXI_WORK/formal_manifest.csv")

        ACTUAL_ROWS=$(( $(wc -l < "$SAMPLE_FILE") - 1 ))
        ACTUAL_BYTES=$(wc -c < "$SAMPLE_FILE")

        if [ "$ACTUAL_ROWS" -le 0 ] ||
            [ "$ACTUAL_ROWS" -ne "$EXPECTED_ROWS" ] ||
            [ "$ACTUAL_BYTES" -ne "$EXPECTED_BYTES" ]; then

            printf 'STOP: row or byte mismatch for month %s.\n' "$MONTH"
            exit 1
        fi

        printf '%s,%s,%s\n' "$MONTH" "$ACTUAL_ROWS" "$ACTUAL_BYTES"

        TOTAL_ROWS=$((TOTAL_ROWS + ACTUAL_ROWS))
        TOTAL_BYTES=$((TOTAL_BYTES + ACTUAL_BYTES))
    done

    if [ "$TOTAL_BYTES" -lt 1800000000 ] ||
        [ "$TOTAL_BYTES" -gt 2000000000 ]; then

        printf 'STOP: sample size is outside the target range.\n'
        exit 1
    fi

    printf '\nCHECKS_PASSED\n'
    printf 'total_sample_rows=%s\n' "$TOTAL_ROWS"
    printf 'total_sample_bytes=%s\n' "$TOTAL_BYTES"

    mkdir -p "$TAXI_RECORDS"

    cp "$TAXI_WORK/formal_manifest.csv" "$TAXI_RECORDS/"
    cp "$TAXI_WORK/source_inventory.csv" "$TAXI_RECORDS/"
    cp "$TAXI_WORK/formal_sample.ready" "$TAXI_RECORDS/"

    printf 'total_sample_rows=%s\ntotal_sample_bytes=%s\n' \
        "$TOTAL_ROWS" "$TOTAL_BYTES" \
        > "$TAXI_RECORDS/verified_sample_totals.txt"

    wc -c < "$TAXI_WORK/tripData2013.zip" \
        > "$TAXI_RECORDS/original_zip_bytes.txt"

    if [ -f "$TAXI_WORK/formal_logs/month9_dedup.txt" ]; then
        cp "$TAXI_WORK/formal_logs/month9_dedup.txt" "$TAXI_RECORDS/"
    fi

    hdfs dfs -mkdir -p "$TAXI_INPUT"
    hdfs dfs -mkdir -p "$TAXI_CALENDAR"

    hdfs dfs -put -f \
        "$TAXI_WORK"/formal_sample/trip_data_*.csv \
        "$TAXI_INPUT/"

    hdfs dfs -put -f \
        "$HOME/nyc2013_linux_hive/data/calendar_2013.csv" \
        "$TAXI_CALENDAR/"

    printf '\nHDFS_UPLOAD_COMPLETED\n'

    hdfs dfs -ls "$TAXI_INPUT"
    hdfs dfs -count "$TAXI_INPUT"
)
