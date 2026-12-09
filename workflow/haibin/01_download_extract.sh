#!/usr/bin/env bash
# Recovered from terminal A; replace YOUR_USER before running.
mkdir -p /tmp/YOUR_USER_taxi2013

cd /tmp/YOUR_USER_taxi2013

wget -c -O tripData2013.zip https://archive.org/download/nycTaxiTripData2013/tripData2013.zip
ZIP_TOOL_DIR="$HOME/nyc2013_linux_hive/tools/7zip"

mkdir -p "$ZIP_TOOL_DIR"

ZIP_TOOL_ARCH=''
ZIP_TOOL_SHA=''

case "$(uname -m)" in
    x86_64)
        ZIP_TOOL_ARCH=x64
        ZIP_TOOL_SHA=2b539cf067b2ad48e1baa5093dbaa8818b73542d1222a0ffde9dc5f2922ea62e
        ;;
    aarch64|arm64)
        ZIP_TOOL_ARCH=arm64
        ZIP_TOOL_SHA=edcc408aacce77da5223728f2eceb5e9f6dc713b8a9df934ad21e2a7f7560627
        ;;
    *)
        printf 'STOP: unsupported architecture.\n'
        ;;
esac

if [ -n "$ZIP_TOOL_ARCH" ]; then
    wget -O "$ZIP_TOOL_DIR/7zip.tar.xz" \
        "https://github.com/ip7z/7zip/releases/download/26.06/7z2606-linux-${ZIP_TOOL_ARCH}.tar.xz" &&
    printf '%s  %s\n' "$ZIP_TOOL_SHA" "$ZIP_TOOL_DIR/7zip.tar.xz" |
        sha256sum -c - &&
    tar -xJf "$ZIP_TOOL_DIR/7zip.tar.xz" -C "$ZIP_TOOL_DIR"
fi
SEVENZIP=''

if [ -x "$ZIP_TOOL_DIR/7zzs" ]; then
    SEVENZIP="$ZIP_TOOL_DIR/7zzs"
elif [ -x "$ZIP_TOOL_DIR/7zz" ]; then
    SEVENZIP="$ZIP_TOOL_DIR/7zz"
else
    printf 'STOP: executable not found.\n'
fi
mkdir -p monthly formal_logs formal_sample
ZIP_TOOL_DIR="$HOME/nyc2013_linux_hive/tools/7zip"

SEVENZIP=''

if [ -x "$ZIP_TOOL_DIR/7zzs" ]; then
    SEVENZIP="$ZIP_TOOL_DIR/7zzs"
elif [ -x "$ZIP_TOOL_DIR/7zz" ]; then
    SEVENZIP="$ZIP_TOOL_DIR/7zz"
else
    printf 'STOP: 7-Zip executable not found.\n'
fi

printf 'SEVENZIP=%s\n' "$SEVENZIP"
set -o pipefail

if [ -n "$SEVENZIP" ]; then
    "$SEVENZIP" x tripData2013.zip 'trip_data_*.csv.zip' \
        -omonthly -aoa -bb1 2>&1 |
        tee formal_logs/extract_7zip.log
fi
SEVENZIP="$HOME/nyc2013_linux_hive/tools/7zip/7zzs"

if [ ! -x "$SEVENZIP" ]; then
    SEVENZIP="$HOME/nyc2013_linux_hive/tools/7zip/7zz"
fi

SEPT_TMP=$(mktemp -d /tmp/YOUR_USER_taxi2013/september_fix.XXXXXX)

printf 'SEPT_TMP=%s\n' "$SEPT_TMP"
"$SEVENZIP" e monthly/trip_data_9.csv.zip trip_data_9.csv \
    -o"$SEPT_TMP" -aos -bb1
(
    cd "$SEPT_TMP" &&
    "$SEVENZIP" a -tzip -mx=1 trip_data_9_single.zip trip_data_9.csv
)
"$SEVENZIP" t "$SEPT_TMP/trip_data_9_single.zip"
"$SEVENZIP" l -slt "$SEPT_TMP/trip_data_9_single.zip" trip_data_9.csv |
awk -F ' = ' '
$1=="Size" {n++; print}
$1=="CRC" {print}
END {printf "csv_entries=%d\n",n}
'
mv monthly/trip_data_9.csv.zip "$SEPT_TMP/trip_data_9_original.csv.zip"
mv "$SEPT_TMP/trip_data_9_single.zip" monthly/trip_data_9.csv.zip
printf 'month=9\noriginal_entries=2\nselected_entries=1\ncsv_bytes=2353003850\ncrc=17D94E91\nbackup=%s\n' \
    "$SEPT_TMP/trip_data_9_original.csv.zip" \
    > formal_logs/month9_dedup.txt
rm -f -- "$SEPT_TMP/trip_data_9.csv"
