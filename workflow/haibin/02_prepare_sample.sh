#!/usr/bin/env bash
# Recovered from terminal A; replace YOUR_USER before running.
sample_year_7zip() {
    set -o pipefail

    local work=/tmp/YOUR_USER_taxi2013
    local tool="$HOME/nyc2013_linux_hive/tools/7zip/7zzs"

    if [ ! -x "$tool" ]; then
        tool="$HOME/nyc2013_linux_hive/tools/7zip/7zz"
    fi

    local target=1900000000
    local lower=1800000000
    local upper=2000000000

    local month archive member bytes total rate attempt
    local rows kept total_bytes total_rows

    if [ ! -x "$tool" ]; then
        printf 'STOP: 7-Zip executable not found.\n'
        return 1
    fi

    mkdir -p "$work/formal_sample" "$work/formal_logs" || return 1

    rm -f "$work/formal_sample.ready"

    printf 'source_month,source_file,source_bytes\n' \
        > "$work/source_inventory.csv" || return 1

    for month in {1..12}; do
        archive="$work/monthly/trip_data_${month}.csv.zip"
        member="trip_data_${month}.csv"

        if ! "$tool" l -slt "$archive" "$member" -bsp0 \
            > "$work/formal_logs/list_${month}.txt" 2>&1; then

            printf 'STOP: cannot list month %s.\n' "$month"
            return 1
        fi

        bytes=$(awk -F ' = ' \
            '$1=="Size" {print $2}' \
            "$work/formal_logs/list_${month}.txt")

        case "$bytes" in
            ''|*[!0-9]*)
                printf 'STOP: invalid CSV size for month %s.\n' "$month"
                return 1
                ;;
        esac

        [ "$bytes" -gt 0 ] || return 1

        printf '%s,%s,%s\n' "$month" "$member" "$bytes" \
            >> "$work/source_inventory.csv"
    done

    total=$(awk -F, \
        'NR>1 {n+=$3} END {printf "%.0f",n}' \
        "$work/source_inventory.csv")

    rate=$(awk -v t="$target" -v n="$total" '
        BEGIN {
            p=int(t*1000000/n)
            if(p>1000000)p=1000000
            print p
        }
    ')

    for attempt in 1 2 3; do
        [ "$rate" -ge 1 ] && [ "$rate" -le 1000000 ] || return 1

        printf 'Attempt %s: sampling_ppm=%s\n' "$attempt" "$rate"

        printf 'source_month,source_file,source_rows,sample_rows,sample_bytes,sampling_ppm\n' \
            > "$work/formal_manifest.csv.part" || return 1

        for month in {1..12}; do
            archive="$work/monthly/trip_data_${month}.csv.zip"
            member="trip_data_${month}.csv"

            printf 'Reading and checking month %s\n' "$month"

            if "$tool" x "$archive" "$member" \
                -so -bso0 -bsp0 -bse2 \
                2> "$work/formal_logs/inner_${month}.log" |
                LC_ALL=C awk \
                    -v rate="$rate" \
                    -v stats="$work/formal_logs/source_rows_${month}.txt" '
                    NR==1 {
                        header=$0

                        gsub(/\r/, "", header)
                        gsub(/[ \t]/, "", header)

                        expected="medallion,hack_license,vendor_id,rate_code,store_and_fwd_flag,pickup_datetime,dropoff_datetime,passenger_count,trip_time_in_secs,trip_distance,pickup_longitude,pickup_latitude,dropoff_longitude,dropoff_latitude"

                        if(header!=expected) {
                            print "Unexpected CSV header" > "/dev/stderr"
                            failed=1
                            exit 2
                        }

                        print
                        next
                    }

                    {
                        accumulator+=rate

                        if(accumulator>=1000000) {
                            print
                            accumulator-=1000000
                        }
                    }

                    END {
                        if(!failed) print NR-1 > stats
                    }
                ' > "$work/formal_sample/trip_data_${month}.csv.part"; then

                rows=$(cat "$work/formal_logs/source_rows_${month}.txt")

                kept=$(( $(wc -l \
                    < "$work/formal_sample/trip_data_${month}.csv.part") - 1 ))

                [ "$rows" -gt 0 ] && [ "$kept" -gt 0 ] || return 1

                bytes=$(wc -c \
                    < "$work/formal_sample/trip_data_${month}.csv.part")

                mv "$work/formal_sample/trip_data_${month}.csv.part" \
                    "$work/formal_sample/trip_data_${month}.csv" || return 1

                printf '%s,%s,%s,%s,%s,%s\n' \
                    "$month" "$member" "$rows" "$kept" "$bytes" "$rate" \
                    >> "$work/formal_manifest.csv.part"
            else
                printf 'STOP: month %s failed. Check formal_logs/inner_%s.log.\n' \
                    "$month" "$month"

                return 1
            fi
        done

        total_bytes=$(awk -F, \
            'NR>1 {n+=$5} END {printf "%.0f",n}' \
            "$work/formal_manifest.csv.part")

        total_rows=$(awk -F, \
            'NR>1 {n+=$4} END {printf "%.0f",n}' \
            "$work/formal_manifest.csv.part")

        printf 'Sample bytes=%s; sample rows=%s\n' \
            "$total_bytes" "$total_rows"

        if [ "$total_bytes" -ge "$lower" ] &&
            [ "$total_bytes" -le "$upper" ]; then

            mv "$work/formal_manifest.csv.part" \
                "$work/formal_manifest.csv" || return 1

            printf 'sample_bytes=%s\nsample_rows=%s\nsampling_ppm=%s\n' \
                "$total_bytes" "$total_rows" "$rate" \
                > "$work/formal_sample.ready" || return 1

            printf 'READY_FOR_HDFS\n'
            return 0
        fi

        rate=$(awk -v p="$rate" -v t="$target" -v n="$total_bytes" '
            BEGIN {
                q=int(p*t/n)
                if(q>1000000)q=1000000
                print q
            }
        ')
    done

    printf 'STOP: sample size is outside the target range.\n'
    return 1
}
sample_year_7zip
